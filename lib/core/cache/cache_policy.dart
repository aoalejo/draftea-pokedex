import 'cache_entry.dart';

/// Vigencia por defecto cuando la API no declara `max-age` (D2, 24 h).
const int defaultMaxAgeSeconds = 86400;

const String _maxAgePrefix = 'max-age=';

/// Política de vigencia de la caché (D2).
abstract final class CachePolicy {
  /// Una entrada está vigente mientras `fetchedAt + maxAgeSeconds` sea posterior a [now].
  ///
  /// [now] se recibe por parámetro para que sea testeable.
  static bool isFresh(CacheEntry entry, DateTime now) =>
      entry.fetchedAt.add(Duration(seconds: entry.maxAgeSeconds)).isAfter(now);
}

/// Lee `max-age` de un header `Cache-Control`.
///
/// Devuelve [defaultMaxAgeSeconds] si el header falta, no trae `max-age` o el
/// valor no se puede leer como un entero no negativo.
int parseMaxAge(String? cacheControl) {
  if (cacheControl == null) return defaultMaxAgeSeconds;

  for (final directive in cacheControl.split(',')) {
    final trimmed = directive.trim().toLowerCase();
    if (!trimmed.startsWith(_maxAgePrefix)) continue;

    final seconds = int.tryParse(trimmed.substring(_maxAgePrefix.length));
    if (seconds == null || seconds < 0) return defaultMaxAgeSeconds;
    return seconds;
  }
  return defaultMaxAgeSeconds;
}
