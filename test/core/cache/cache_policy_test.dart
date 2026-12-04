import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/cache/cache_policy.dart';

void main() {
  final fetchedAt = DateTime.utc(2026, 12, 4, 12);

  CacheEntry entryWithMaxAge(int maxAgeSeconds) => CacheEntry(
    schemaVersion: cacheSchemaVersion,
    fetchedAt: fetchedAt,
    maxAgeSeconds: maxAgeSeconds,
    payload: const {},
  );

  group('isFresh', () {
    final entry = entryWithMaxAge(defaultMaxAgeSeconds);

    test('is fresh right after the download', () {
      expect(CachePolicy.isFresh(entry, fetchedAt), isTrue);
    });

    test('is fresh one second before max-age runs out', () {
      final now = fetchedAt.add(
        const Duration(seconds: defaultMaxAgeSeconds - 1),
      );
      expect(CachePolicy.isFresh(entry, now), isTrue);
    });

    test('is stale exactly at the limit', () {
      final now = fetchedAt.add(const Duration(seconds: defaultMaxAgeSeconds));
      expect(CachePolicy.isFresh(entry, now), isFalse);
    });

    test('is stale after the limit', () {
      final now = fetchedAt.add(
        const Duration(seconds: defaultMaxAgeSeconds + 1),
      );
      expect(CachePolicy.isFresh(entry, now), isFalse);
    });

    test('compares instants even when now is in local time', () {
      final localNow = fetchedAt.add(const Duration(hours: 1)).toLocal();
      expect(CachePolicy.isFresh(entryWithMaxAge(7200), localNow), isTrue);
    });

    test('a max-age of 0 is stale as soon as it is saved', () {
      expect(CachePolicy.isFresh(entryWithMaxAge(0), fetchedAt), isFalse);
    });
  });

  group('parseMaxAge', () {
    test('returns 86400 when the header is missing', () {
      expect(parseMaxAge(null), 86400);
    });

    test('reads max-age from a single directive', () {
      expect(parseMaxAge('max-age=3600'), 3600);
    });

    test('finds max-age among other directives, with spaces', () {
      expect(parseMaxAge('public, max-age=600, must-revalidate'), 600);
    });

    test('is case-insensitive on the directive name', () {
      expect(parseMaxAge('Max-Age=120'), 120);
    });

    test('accepts max-age=0', () {
      expect(parseMaxAge('max-age=0'), 0);
    });

    test('falls back to 86400 when the header has no max-age', () {
      expect(parseMaxAge('no-cache, public'), 86400);
    });

    test('falls back to 86400 when the value is not a number', () {
      expect(parseMaxAge('max-age=soon'), 86400);
      expect(parseMaxAge('max-age='), 86400);
    });

    test('falls back to 86400 when the value is negative', () {
      expect(parseMaxAge('max-age=-1'), 86400);
    });

    test('falls back to 86400 for an empty header', () {
      expect(parseMaxAge(''), 86400);
    });
  });
}
