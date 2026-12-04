import 'package:equatable/equatable.dart';

/// Versión del formato que se guarda en la caché (contracts/local-storage.md).
/// Una entrada con otra versión se descarta.
const int cacheSchemaVersion = 1;

/// Una página o un detalle guardado en `hive_ce` (D11).
final class CacheEntry extends Equatable {
  const CacheEntry({
    required this.schemaVersion,
    required this.fetchedAt,
    required this.maxAgeSeconds,
    required this.payload,
    this.etag,
  });

  final int schemaVersion;

  /// Momento de la última descarga correcta (200 o 304), en UTC.
  final DateTime fetchedAt;

  /// Vigencia declarada por la API (`Cache-Control: max-age`), o 86400.
  final int maxAgeSeconds;

  /// Solo en mobile: en web el ETag no es legible.
  final String? etag;

  /// El DTO recortado (página o detalle), como mapa JSON.
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'fetchedAt': fetchedAt.toUtc().toIso8601String(),
    'maxAgeSeconds': maxAgeSeconds,
    'etag': etag,
    'payload': payload,
  };

  /// Lanza [FormatException] si falta un campo, tiene otro tipo o la fecha no parsea.
  factory CacheEntry.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    final fetchedAt = json['fetchedAt'];
    final maxAgeSeconds = json['maxAgeSeconds'];
    final etag = json['etag'];
    final payload = json['payload'];

    if (schemaVersion is! int ||
        fetchedAt is! String ||
        maxAgeSeconds is! int ||
        (etag != null && etag is! String) ||
        payload is! Map<String, dynamic>) {
      throw const FormatException('Cache entry has missing or mistyped fields');
    }

    return CacheEntry(
      schemaVersion: schemaVersion,
      fetchedAt: DateTime.parse(fetchedAt).toUtc(),
      maxAgeSeconds: maxAgeSeconds,
      etag: etag as String?,
      payload: payload,
    );
  }

  @override
  List<Object?> get props => [
    schemaVersion,
    fetchedAt,
    maxAgeSeconds,
    etag,
    payload,
  ];
}
