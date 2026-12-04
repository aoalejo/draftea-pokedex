import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:pokedex/core/cache/cache_policy.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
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

  RemotePage _parse(Response<Object?> response, int offset) {
    final status = response.statusCode;
    if (status == null || status < 200 || status >= 300) {
      throw const UnexpectedFailure();
    }

    final data = response.data;
    if (data is! Map<String, dynamic>) throw const UnexpectedFailure();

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
