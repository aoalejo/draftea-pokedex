import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:pokedex/core/cache/cache_entry.dart';

/// Guarda páginas y detalles en `hive_ce` como JSON (D11, contracts/local-storage.md).
///
/// Una entrada que no valida (JSON roto, campos de otro tipo o `schemaVersion`
/// distinto) se borra y la lectura devuelve `null`: nunca rompe la app (FR-018).
/// Un error del almacenamiento (caja cerrada, IndexedDB bloqueado) también se
/// absorbe: leer devuelve `null` y escribir o borrar no hace nada (D35).
final class PokemonLocalDataSource {
  PokemonLocalDataSource({
    required Box<String> pagesBox,
    required Box<String> detailsBox,
  }) : _pagesBox = pagesBox,
       _detailsBox = detailsBox;

  /// Fuente sin cajas, para cuando no se pueden abrir: no guarda nada (D35).
  PokemonLocalDataSource.disabled() : _pagesBox = null, _detailsBox = null;

  static const String pagesBoxName = 'pokedex_pages_v1';
  static const String detailsBoxName = 'pokedex_details_v1';

  final Box<String>? _pagesBox;
  final Box<String>? _detailsBox;

  Future<CacheEntry?> readPage(int offset) =>
      _read(_pagesBox, 'offset:$offset');

  Future<void> writePage(int offset, CacheEntry entry) =>
      _write(_pagesBox, 'offset:$offset', entry);

  Future<void> deletePage(int offset) => _delete(_pagesBox, 'offset:$offset');

  Future<CacheEntry?> readDetail(int id) => _read(_detailsBox, 'id:$id');

  Future<void> writeDetail(int id, CacheEntry entry) =>
      _write(_detailsBox, 'id:$id', entry);

  Future<void> deleteDetail(int id) => _delete(_detailsBox, 'id:$id');

  Future<CacheEntry?> _read(Box<String>? box, String key) async {
    if (box == null) return null;
    try {
      final raw = box.get(key);
      if (raw == null) return null;

      final entry = _tryDecode(raw);
      if (entry != null && entry.schemaVersion == cacheSchemaVersion) {
        return entry;
      }

      await box.delete(key);
      return null;
    } catch (error) {
      _logStorageError('leer $key', error);
      return null;
    }
  }

  Future<void> _write(Box<String>? box, String key, CacheEntry entry) async {
    if (box == null) return;
    try {
      await box.put(key, jsonEncode(entry.toJson()));
    } catch (error) {
      _logStorageError('escribir $key', error);
    }
  }

  Future<void> _delete(Box<String>? box, String key) async {
    if (box == null) return;
    try {
      await box.delete(key);
    } catch (error) {
      _logStorageError('borrar $key', error);
    }
  }

  CacheEntry? _tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return CacheEntry.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  void _logStorageError(String action, Object error) {
    if (kDebugMode) {
      debugPrint('PokemonLocalDataSource: no se pudo $action: $error');
    }
  }
}
