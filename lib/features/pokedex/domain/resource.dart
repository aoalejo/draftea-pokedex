import 'package:equatable/equatable.dart';
import 'package:pokedex/core/errors/failures.dart';

/// De dónde salió un dato: la caché local o la red.
enum DataSource { cache, network }

/// Lo que emite el repositorio: un dato (de caché o de red) o una falla.
sealed class Resource<T> extends Equatable {
  const Resource();
}

/// Un dato disponible. [fetchedAt] es el momento de la última descarga correcta.
final class ResourceData<T> extends Resource<T> {
  const ResourceData({
    required this.value,
    required this.source,
    required this.fetchedAt,
  });

  final T value;
  final DataSource source;
  final DateTime fetchedAt;

  @override
  List<Object?> get props => [value, source, fetchedAt];
}

/// Una falla. [cached] es lo último que se mostró, si había algo, para conservarlo en pantalla.
final class ResourceFailure<T> extends Resource<T> {
  const ResourceFailure({required this.failure, this.cached});

  final Failure failure;
  final T? cached;

  @override
  List<Object?> get props => [failure, cached];
}
