import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pokedex/core/cache/cache_policy.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/cached_resource_loader.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokedex_size.dart';

/// Tamaño de página del listado (FR-003).
const int pokemonPageLimit = 30;

/// Pide páginas del listado y detalles a la PokéAPI con [Dio] (D12).
///
/// Devuelve un [RemoteResult]: `RemoteFresh` con el valor nuevo (200) o
/// `RemoteNotModified` si el ETag enviado sigue vigente (304). Los errores
/// salen como [Failure] tipados: [NetworkFailure] si no hubo respuesta (sin red
/// o timeout), [NotFoundFailure] para un 404 y [UnexpectedFailure] para el resto.
final class PokeApiRemoteDataSource {
  PokeApiRemoteDataSource(this._dio);

  final Dio _dio;

  /// Trae la página que empieza en [offset], sin pasar del #1025 (D9).
  ///
  /// Con [etag] manda `If-None-Match` (solo en mobile, contracts/pokeapi.md).
  /// Con [forceRefresh] manda `Cache-Control: no-cache` (D46).
  Future<RemoteResult<PokemonPage>> fetchPage(
    int offset, {
    String? etag,
    bool forceRefresh = false,
  }) {
    assert(offset >= 0 && offset < pokedexSize);
    final limit = math.min(pokemonPageLimit, pokedexSize - offset);

    return _get<PokemonPage>(
      'pokemon',
      query: {'offset': offset, 'limit': limit},
      etag: etag,
      forceRefresh: forceRefresh,
      parse: (data) => PokemonPageDto.fromApi(data, offset),
    );
  }

  /// Trae el detalle de [id] (`pokemon/{id}/`). Solo se pide al abrirlo (constitución V).
  ///
  /// Con [etag] manda `If-None-Match` (solo en mobile, contracts/pokeapi.md).
  /// Con [forceRefresh] manda `Cache-Control: no-cache` (D46).
  Future<RemoteResult<PokemonDetail>> fetchDetail(
    int id, {
    String? etag,
    bool forceRefresh = false,
  }) {
    return _get<PokemonDetail>(
      'pokemon/$id/',
      etag: etag,
      forceRefresh: forceRefresh,
      parse: PokemonDetailDto.fromApi,
    );
  }

  Future<RemoteResult<T>> _get<T>(
    String path, {
    Map<String, dynamic>? query,
    String? etag,
    required bool forceRefresh,
    required T Function(Map<String, dynamic> data) parse,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query,
        options: Options(
          headers: _conditionalHeaders(etag, forceRefresh: forceRefresh),
        ),
      );
      // El 304 se resuelve antes de validar el cuerpo: no tiene JSON y no es un error.
      if (response.statusCode == 304) {
        return RemoteNotModified<T>(
          maxAgeSeconds: parseMaxAge(response.headers.value('cache-control')),
        );
      }
      return RemoteFresh<T>(
        value: _parseBody(response, parse),
        maxAgeSeconds: parseMaxAge(response.headers.value('cache-control')),
        etag: _readEtag(response),
      );
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  /// `If-None-Match` solo si hay ETag guardado y no es web: en web el ETag no es
  /// legible por CORS, así que no se manda. Por eso un refresco forzado manda
  /// `Cache-Control: no-cache`, que saltea la caché HTTP del navegador (D46).
  Map<String, String> _conditionalHeaders(
    String? etag, {
    required bool forceRefresh,
  }) {
    return {
      if (etag != null && !kIsWeb) 'If-None-Match': etag,
      if (forceRefresh) 'Cache-Control': 'no-cache',
    };
  }

  String? _readEtag(Response<Object?> response) {
    if (kIsWeb) return null;
    return response.headers.value('etag');
  }

  T _parseBody<T>(
    Response<Object?> response,
    T Function(Map<String, dynamic> data) parse,
  ) {
    final data = _jsonBody(response);
    try {
      return parse(data);
    } on FormatException {
      throw const UnexpectedFailure();
    }
  }

  /// Valida el status y que el cuerpo sea un objeto JSON. Cualquier otra cosa es [UnexpectedFailure].
  Map<String, dynamic> _jsonBody(Response<Object?> response) {
    final status = response.statusCode;
    if (status == null || status < 200 || status >= 300) {
      throw const UnexpectedFailure();
    }

    final data = response.data;
    if (data is! Map<String, dynamic>) throw const UnexpectedFailure();
    return data;
  }

  Failure _mapDioException(DioException error) {
    final response = error.response;
    if (response?.statusCode == 404) return const NotFoundFailure();
    if (response != null) return const UnexpectedFailure();

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => const NetworkFailure(),
      _ => const UnexpectedFailure(),
    };
  }
}
