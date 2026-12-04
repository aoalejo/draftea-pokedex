import 'dart:convert';

import 'package:hive_ce/hive.dart';
import 'package:pokedex/core/cache/cache_entry.dart';

/// Guarda páginas y detalles en `hive_ce` como JSON (D11, contracts/local-storage.md).
///
/// Una entrada que no valida (JSON roto, campos de otro tipo o `schemaVersion`
/// distinto) se borra y la lectura devuelve `null`: nunca rompe la app (FR-018).
final class PokemonLocalDataSource {
  PokemonLocalDataSource({
    required Box<String> pagesBox,
    required Box<String> detailsBox,
  }) : _pagesBox = pagesBox,
       _detailsBox = detailsBox;

  static const String pagesBoxName = 'pokedex_pages_v1';
  static const String detailsBoxName = 'pokedex_details_v1';

  final Box<String> _pagesBox;
  final Box<String> _detailsBox;

  Future<CacheEntry?> readPage(int offset) =>
      _read(_pagesBox, 'offset:$offset');

  Future<void> writePage(int offset, CacheEntry entry) =>
      _write(_pagesBox, 'offset:$offset', entry);

  Future<CacheEntry?> readDetail(int id) => _read(_detailsBox, 'id:$id');

  Future<void> writeDetail(int id, CacheEntry entry) =>
      _write(_detailsBox, 'id:$id', entry);

  Future<CacheEntry?> _read(Box<String> box, String key) async {
    final raw = box.get(key);
    if (raw == null) return null;

    final entry = _tryDecode(raw);
    if (entry != null && entry.schemaVersion == cacheSchemaVersion) {
      return entry;
    }

    await box.delete(key);
    return null;
  }

  Future<void> _write(Box<String> box, String key, CacheEntry entry) =>
      box.put(key, jsonEncode(entry.toJson()));

  CacheEntry? _tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return CacheEntry.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }
}
