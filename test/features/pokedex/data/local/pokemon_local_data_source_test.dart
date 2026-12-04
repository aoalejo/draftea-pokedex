import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/features/pokedex/data/local/pokemon_local_data_source.dart';

void main() {
  late Directory hiveDir;
  late Box<String> pagesBox;
  late Box<String> detailsBox;
  late PokemonLocalDataSource source;

  final entry = CacheEntry(
    schemaVersion: cacheSchemaVersion,
    fetchedAt: DateTime.utc(2026, 12, 4, 13, 5),
    maxAgeSeconds: 86400,
    etag: 'W/"1a2b3c"',
    payload: const {
      'offset': 0,
      'items': [
        {'id': 1, 'name': 'bulbasaur'},
      ],
    },
  );

  setUp(() async {
    hiveDir = Directory.systemTemp.createTempSync('hive_test');
    Hive.init(hiveDir.path);
    pagesBox = await Hive.openBox<String>(PokemonLocalDataSource.pagesBoxName);
    detailsBox = await Hive.openBox<String>(
      PokemonLocalDataSource.detailsBoxName,
    );
    source = PokemonLocalDataSource(pagesBox: pagesBox, detailsBox: detailsBox);
  });

  tearDown(() async {
    await Hive.close();
    hiveDir.deleteSync(recursive: true);
  });

  group('round trip', () {
    test('returns a written page', () async {
      await source.writePage(0, entry);

      expect(await source.readPage(0), entry);
    });

    test('returns a written detail', () async {
      final detail = CacheEntry(
        schemaVersion: cacheSchemaVersion,
        fetchedAt: DateTime.utc(2026, 12, 4),
        maxAgeSeconds: 86400,
        payload: const {'id': 25, 'name': 'pikachu'},
      );
      await source.writeDetail(25, detail);

      expect(await source.readDetail(25), detail);
    });

    test('stores pages and details under their documented keys', () async {
      await source.writePage(30, entry);
      await source.writeDetail(25, entry);

      expect(pagesBox.containsKey('offset:30'), isTrue);
      expect(detailsBox.containsKey('id:25'), isTrue);
      expect(pagesBox.containsKey('id:25'), isFalse);
    });

    test('returns null for a key that was never written', () async {
      expect(await source.readPage(60), isNull);
      expect(await source.readDetail(7), isNull);
    });

    test('keeps a page and a detail with the same number apart', () async {
      await source.writePage(25, entry);

      expect(await source.readDetail(25), isNull);
    });
  });

  group('invalid entries are deleted and read as absent', () {
    test('a payload that is not JSON', () async {
      await pagesBox.put('offset:0', 'esto no es json');

      expect(await source.readPage(0), isNull);
      expect(pagesBox.containsKey('offset:0'), isFalse);
    });

    test('JSON that is not an object', () async {
      await detailsBox.put('id:25', '[1, 2, 3]');

      expect(await source.readDetail(25), isNull);
      expect(detailsBox.containsKey('id:25'), isFalse);
    });

    test('a field with an unexpected type', () async {
      await pagesBox.put(
        'offset:0',
        jsonEncode({...entry.toJson(), 'maxAgeSeconds': '86400'}),
      );

      expect(await source.readPage(0), isNull);
      expect(pagesBox.containsKey('offset:0'), isFalse);
    });

    test('a missing required field', () async {
      final json = entry.toJson()..remove('payload');
      await detailsBox.put('id:25', jsonEncode(json));

      expect(await source.readDetail(25), isNull);
      expect(detailsBox.containsKey('id:25'), isFalse);
    });

    test('a date that does not parse', () async {
      await pagesBox.put(
        'offset:0',
        jsonEncode({...entry.toJson(), 'fetchedAt': 'ayer'}),
      );

      expect(await source.readPage(0), isNull);
      expect(pagesBox.containsKey('offset:0'), isFalse);
    });
  });

  test('an old schemaVersion is deleted and read as absent', () async {
    final old = jsonEncode({...entry.toJson(), 'schemaVersion': 0});
    await pagesBox.put('offset:0', old);

    expect(await source.readPage(0), isNull);
    expect(pagesBox.containsKey('offset:0'), isFalse);
  });

  test('deleting a damaged entry leaves the valid ones alone', () async {
    await source.writePage(30, entry);
    await pagesBox.put('offset:0', 'roto');

    expect(await source.readPage(0), isNull);
    expect(await source.readPage(30), entry);
  });

  group('deletes', () {
    test('deletePage removes only that page', () async {
      await source.writePage(0, entry);
      await source.writePage(30, entry);

      await source.deletePage(0);

      expect(await source.readPage(0), isNull);
      expect(await source.readPage(30), entry);
    });

    test('deleteDetail removes only that detail', () async {
      await source.writeDetail(25, entry);
      await source.writeDetail(4, entry);

      await source.deleteDetail(25);

      expect(await source.readDetail(25), isNull);
      expect(await source.readDetail(4), entry);
    });
  });

  group('storage errors are absorbed', () {
    setUp(() async {
      await pagesBox.close();
      await detailsBox.close();
    });

    test('reading from a closed box returns null', () async {
      expect(await source.readPage(0), isNull);
      expect(await source.readDetail(25), isNull);
    });

    test('writing to a closed box does nothing and does not throw', () async {
      await expectLater(source.writePage(0, entry), completes);
      await expectLater(source.writeDetail(25, entry), completes);
    });

    test(
      'deleting from a closed box does nothing and does not throw',
      () async {
        await expectLater(source.deletePage(0), completes);
        await expectLater(source.deleteDetail(25), completes);
      },
    );
  });

  group('disabled source', () {
    test('never stores anything and always reads null', () async {
      final disabled = PokemonLocalDataSource.disabled();

      await disabled.writePage(0, entry);
      await disabled.writeDetail(25, entry);

      expect(await disabled.readPage(0), isNull);
      expect(await disabled.readDetail(25), isNull);
    });

    test('deletes do nothing and do not throw', () async {
      final disabled = PokemonLocalDataSource.disabled();

      await expectLater(disabled.deletePage(0), completes);
      await expectLater(disabled.deleteDetail(25), completes);
    });
  });
}
