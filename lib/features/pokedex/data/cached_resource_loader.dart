import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/cache/cache_policy.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

/// Lo que devuelve la fuente remota para un recurso (T037 la adapta desde `dio`).
sealed class RemoteResult<T> {
  const RemoteResult();
}

/// 200: un valor nuevo, con su vigencia y su ETag (mobile).
final class RemoteFresh<T> extends RemoteResult<T> {
  const RemoteFresh({
    required this.value,
    required this.maxAgeSeconds,
    this.etag,
  });

  final T value;
  final int maxAgeSeconds;
  final String? etag;
}

/// 304: lo guardado sigue siendo válido; solo cambia la vigencia.
final class RemoteNotModified<T> extends RemoteResult<T> {
  const RemoteNotModified({required this.maxAgeSeconds});

  final int maxAgeSeconds;
}

/// Algoritmo cache-then-network de D2 y D12 (plan.md, "Motor de caché").
///
/// Emite lo guardado y después lo remoto, y cierra el stream. La fuente local,
/// la remota y el reloj llegan por constructor para poder probarlo sin red.
final class CachedResourceLoader<T> {
  CachedResourceLoader({
    required this.readEntry,
    required this.writeEntry,
    required this.deleteEntry,
    required this.fetchRemote,
    required this.fromJson,
    required this.toJson,
    required this.now,
    required this.isWeb,
  });

  final Future<CacheEntry?> Function(String key) readEntry;
  final Future<void> Function(String key, CacheEntry entry) writeEntry;
  final Future<void> Function(String key) deleteEntry;

  /// Recibe el ETag guardado (null si no hay o si es web). Con `forceRefresh` la
  /// fuente tiene que saltear la caché HTTP del navegador (D46).
  final Future<RemoteResult<T>> Function(
    String key,
    String? etag, {
    required bool forceRefresh,
  })
  fetchRemote;
  final T Function(Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T value) toJson;
  final DateTime Function() now;

  /// En web el ETag no es legible: no se manda ni se guarda.
  final bool isWeb;

  final Map<String, Future<RemoteResult<T>>> _inFlight = {};

  Stream<Resource<T>> watch(String key, {bool forceRefresh = false}) async* {
    final stored = await _readStored(key);

    if (stored != null &&
        !forceRefresh &&
        CachePolicy.isFresh(stored.entry, now())) {
      yield _fromCache(stored);
      return;
    }
    if (stored != null) yield _fromCache(stored);

    final RemoteResult<T> remote;
    try {
      remote = await _fetchShared(
        key,
        isWeb ? null : stored?.entry.etag,
        forceRefresh: forceRefresh,
      );
    } on Failure catch (failure) {
      yield ResourceFailure<T>(failure: failure, cached: stored?.value);
      return;
    } catch (_) {
      yield ResourceFailure<T>(
        failure: const UnexpectedFailure(),
        cached: stored?.value,
      );
      return;
    }

    yield await _store(key, remote, stored);
  }

  /// Un solo pedido remoto por clave: si ya hay uno en curso, se reutiliza.
  Future<RemoteResult<T>> _fetchShared(
    String key,
    String? etag, {
    required bool forceRefresh,
  }) {
    return _inFlight.putIfAbsent(
      key,
      () =>
          Future.sync(
            () => fetchRemote(key, etag, forceRefresh: forceRefresh),
          ).whenComplete(() {
            _inFlight.remove(key);
          }),
    );
  }

  Future<_Stored<T>?> _readStored(String key) async {
    final entry = await readEntry(key);
    if (entry == null) return null;

    final value = entry.schemaVersion == cacheSchemaVersion
        ? _tryParse(entry.payload)
        : null;
    if (value == null) {
      await deleteEntry(key);
      return null;
    }
    return _Stored<T>(entry: entry, value: value);
  }

  T? _tryParse(Map<String, dynamic> payload) {
    try {
      return fromJson(payload);
    } catch (_) {
      return null;
    }
  }

  Future<Resource<T>> _store(
    String key,
    RemoteResult<T> remote,
    _Stored<T>? stored,
  ) async {
    final fetchedAt = now();
    switch (remote) {
      case RemoteFresh<T>(:final value, :final maxAgeSeconds, :final etag):
        await writeEntry(
          key,
          CacheEntry(
            schemaVersion: cacheSchemaVersion,
            fetchedAt: fetchedAt,
            maxAgeSeconds: maxAgeSeconds,
            etag: isWeb ? null : etag,
            payload: toJson(value),
          ),
        );
        return ResourceData<T>(
          value: value,
          source: DataSource.network,
          fetchedAt: fetchedAt,
        );
      case RemoteNotModified<T>(:final maxAgeSeconds):
        if (stored == null) {
          return ResourceFailure<T>(failure: const UnexpectedFailure());
        }
        await writeEntry(
          key,
          CacheEntry(
            schemaVersion: cacheSchemaVersion,
            fetchedAt: fetchedAt,
            maxAgeSeconds: maxAgeSeconds,
            etag: stored.entry.etag,
            payload: stored.entry.payload,
          ),
        );
        return ResourceData<T>(
          value: stored.value,
          source: DataSource.network,
          fetchedAt: fetchedAt,
        );
    }
  }

  Resource<T> _fromCache(_Stored<T> stored) => ResourceData<T>(
    value: stored.value,
    source: DataSource.cache,
    fetchedAt: stored.entry.fetchedAt,
  );
}

final class _Stored<T> {
  const _Stored({required this.entry, required this.value});

  final CacheEntry entry;
  final T value;
}
