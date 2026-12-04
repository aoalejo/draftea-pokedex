import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:pokedex/core/cache/cache_policy.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokedex_size.dart';

/// Tamaño de página del listado (FR-003).
const int pokemonPageLimit = 30;

/// Una página traída de la red, con lo que la caché necesita para guardarla.
final class RemotePage extends Equatable {
  const RemotePage({
    required this.page,
    required this.maxAgeSeconds,
    this.etag,
  });

  final PokemonPage page;

  /// `max-age` de `Cache-Control`, o 86400 si la API no lo envía.
  final int maxAgeSeconds;

  /// Solo se usa en mobile (T037). Puede faltar.
  final String? etag;

  @override
  List<Object?> get props => [page, maxAgeSeconds, etag];
}

/// Un detalle traído de la red, con lo que la caché necesita para guardarlo.
final class RemoteDetail extends Equatable {
  const RemoteDetail({
    required this.detail,
    required this.maxAgeSeconds,
    this.etag,
  });

  final PokemonDetail detail;

  /// `max-age` de `Cache-Control`, o 86400 si la API no lo envía.
  final int maxAgeSeconds;

  /// Solo se usa en mobile (T037). Puede faltar.
  final String? etag;

  @override
  List<Object?> get props => [detail, maxAgeSeconds, etag];
}

/// Pide páginas del listado a la PokéAPI con [Dio] (D12).
///
/// Los errores salen como [Failure] tipados: [NetworkFailure] si no hubo
/// respuesta (sin red o timeout), [NotFoundFailure] para un 404 y
/// [UnexpectedFailure] para el resto.
final class PokeApiRemoteDataSource {
  PokeApiRemoteDataSource(this._dio);

  final Dio _dio;

  /// Trae la página que empieza en [offset], sin pasar del #1025 (D9).
  Future<RemotePage> fetchPage(int offset) async {
    assert(offset >= 0 && offset < pokedexSize);
    final limit = math.min(pokemonPageLimit, pokedexSize - offset);

    try {
      final response = await _dio.get<Object?>(
        'pokemon',
        queryParameters: {'offset': offset, 'limit': limit},
      );
      return _parse(response, offset);
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  /// Trae el detalle de [id] (`pokemon/{id}/`). Solo se pide al abrirlo (constitución V).
  Future<RemoteDetail> fetchDetail(int id) async {
    try {
      final response = await _dio.get<Object?>('pokemon/$id/');
      return _parseDetail(response);
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  RemotePage _parse(Response<Object?> response, int offset) {
    final data = _jsonBody(response);
    try {
      return RemotePage(
        page: PokemonPageDto.fromApi(data, offset),
        maxAgeSeconds: parseMaxAge(response.headers.value('cache-control')),
        etag: response.headers.value('etag'),
      );
    } on FormatException {
      throw const UnexpectedFailure();
    }
  }

  RemoteDetail _parseDetail(Response<Object?> response) {
    final data = _jsonBody(response);
    try {
      return RemoteDetail(
        detail: PokemonDetailDto.fromApi(data),
        maxAgeSeconds: parseMaxAge(response.headers.value('cache-control')),
        etag: response.headers.value('etag'),
      );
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
