import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';

void main() {
  final entry = CacheEntry(
    schemaVersion: cacheSchemaVersion,
    fetchedAt: DateTime.utc(2026, 12, 4, 13, 5),
    maxAgeSeconds: 86400,
    etag: 'W/"1a2b3c"',
    payload: const {
      'id': 25,
      'types': [
        {'slot': 1, 'name': 'electric'},
      ],
    },
  );

  test('round-trips through JSON', () {
    final json = entry.toJson();

    expect(json['fetchedAt'], '2026-12-04T13:05:00.000Z');
    expect(CacheEntry.fromJson(json), entry);
  });

  test('keeps a null etag', () {
    final withoutEtag = CacheEntry(
      schemaVersion: cacheSchemaVersion,
      fetchedAt: DateTime.utc(2026, 12, 4),
      maxAgeSeconds: 60,
      payload: const {},
    );

    expect(CacheEntry.fromJson(withoutEtag.toJson()), withoutEtag);
  });

  test('reads fetchedAt as UTC even when the string has an offset', () {
    final parsed = CacheEntry.fromJson({
      'schemaVersion': 1,
      'fetchedAt': '2026-12-04T10:05:00-03:00',
      'maxAgeSeconds': 86400,
      'etag': null,
      'payload': <String, dynamic>{},
    });

    expect(parsed.fetchedAt, DateTime.utc(2026, 12, 4, 13, 5));
    expect(parsed.fetchedAt.isUtc, isTrue);
  });

  group('fromJson rejects invalid entries with FormatException', () {
    Map<String, dynamic> valid() => entry.toJson();

    test('when a required field is missing', () {
      final json = valid()..remove('maxAgeSeconds');
      expect(() => CacheEntry.fromJson(json), throwsFormatException);
    });

    test('when a field has an unexpected type', () {
      expect(
        () => CacheEntry.fromJson(valid()..['schemaVersion'] = '1'),
        throwsFormatException,
      );
      expect(
        () => CacheEntry.fromJson(valid()..['maxAgeSeconds'] = 86400.5),
        throwsFormatException,
      );
      expect(
        () => CacheEntry.fromJson(valid()..['etag'] = 7),
        throwsFormatException,
      );
    });

    test('when payload is not a JSON object', () {
      expect(
        () => CacheEntry.fromJson(valid()..['payload'] = [1, 2]),
        throwsFormatException,
      );
    });

    test('when fetchedAt does not parse as a date', () {
      expect(
        () => CacheEntry.fromJson(valid()..['fetchedAt'] = 'ayer'),
        throwsFormatException,
      );
    });
  });
}
