import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/cached_resource_loader.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

typedef _Fetch =
    Future<RemoteResult<String>> Function(String key, String? etag);

final DateTime _now = DateTime.utc(2026, 12, 4, 13);
final DateTime _fresh = _now.subtract(const Duration(hours: 1));
final DateTime _expired = _now.subtract(const Duration(hours: 25));

CacheEntry _entry(
  DateTime fetchedAt, {
  String name = 'pikachu',
  Map<String, dynamic>? payload,
}) => CacheEntry(
  schemaVersion: cacheSchemaVersion,
  fetchedAt: fetchedAt,
  maxAgeSeconds: 86400,
  etag: 'W/"old"',
  payload: payload ?? {'name': name},
);

ResourceData<String> _cache(String value, DateTime at) =>
    ResourceData(value: value, source: DataSource.cache, fetchedAt: at);

ResourceData<String> _network(String value) =>
    ResourceData(value: value, source: DataSource.network, fetchedAt: _now);

ResourceFailure<String> _failure(Failure failure, [String? cached]) =>
    ResourceFailure(failure: failure, cached: cached);

RemoteFresh<String> _ok(String value, {String? etag}) =>
    RemoteFresh(value: value, maxAgeSeconds: 86400, etag: etag);

void main() {
  late Map<String, CacheEntry> store;
  late List<(String, String?)> remoteCalls;
  late List<bool> forceFlags;

  CachedResourceLoader<String> loaderWith({_Fetch? fetch, bool isWeb = false}) {
    Future<RemoteResult<String>> noNetwork(String key, String? etag) async =>
        throw const NetworkFailure();
    return CachedResourceLoader<String>(
      readEntry: (key) async => store[key],
      writeEntry: (key, entry) async {
        store[key] = entry;
      },
      deleteEntry: (key) async {
        store.remove(key);
      },
      fetchRemote: (key, etag, {required forceRefresh}) {
        remoteCalls.add((key, etag));
        forceFlags.add(forceRefresh);
        return (fetch ?? noNetwork)(key, etag);
      },
      fromJson: (json) => json['name'] as String,
      toJson: (value) => {'name': value},
      now: () => _now,
      isWeb: isWeb,
    );
  }

  Future<List<Resource<String>>> watch(
    CachedResourceLoader<String> loader, {
    bool forceRefresh = false,
  }) => loader.watch('k', forceRefresh: forceRefresh).toList();

  setUp(() {
    store = {};
    remoteCalls = [];
    forceFlags = [];
  });

  test('vigente: entrega lo guardado y no consulta', () async {
    store['k'] = _entry(_fresh);

    expect(await watch(loaderWith()), [_cache('pikachu', _fresh)]);
    expect(remoteCalls, isEmpty);
  });

  test(
    'vencido con 200: entrega lo guardado, luego lo nuevo, y guarda',
    () async {
      store['k'] = _entry(_expired);

      final emitted = await watch(
        loaderWith(
          fetch: (_, _) async => const RemoteFresh(
            value: 'raichu',
            maxAgeSeconds: 3600,
            etag: 'W/"new"',
          ),
        ),
      );

      expect(emitted, [_cache('pikachu', _expired), _network('raichu')]);
      expect(remoteCalls, [('k', 'W/"old"')]);
      expect(store['k']?.payload, {'name': 'raichu'});
      expect(store['k']?.fetchedAt, _now);
      expect(store['k']?.maxAgeSeconds, 3600);
      expect(store['k']?.etag, 'W/"new"');
    },
  );

  test(
    'vencido con 304: renueva fetchedAt y conserva payload y ETag',
    () async {
      store['k'] = _entry(_expired);

      final emitted = await watch(
        loaderWith(
          fetch: (_, _) async => const RemoteNotModified(maxAgeSeconds: 86400),
        ),
      );

      expect(emitted, [_cache('pikachu', _expired), _network('pikachu')]);
      expect(store['k']?.fetchedAt, _now);
      expect(store['k']?.payload, {'name': 'pikachu'});
      expect(store['k']?.etag, 'W/"old"');
    },
  );

  test('304 sin nada guardado: falla inesperada y no escribe nada', () async {
    final emitted = await watch(
      loaderWith(
        fetch: (_, _) async => const RemoteNotModified(maxAgeSeconds: 86400),
      ),
    );

    expect(emitted, [_failure(const UnexpectedFailure())]);
    expect(store, isEmpty);
  });

  test(
    'forceRefresh sobre algo vigente: entrega lo guardado y consulta',
    () async {
      store['k'] = _entry(_fresh);

      final emitted = await watch(
        loaderWith(fetch: (_, _) async => _ok('raichu')),
        forceRefresh: true,
      );

      expect(emitted, [_cache('pikachu', _fresh), _network('raichu')]);
      expect(remoteCalls, hasLength(1));
    },
  );

  test(
    'watch con forceRefresh pasa forceRefresh: true a la fuente remota',
    () async {
      store['k'] = _entry(_fresh);

      await watch(
        loaderWith(fetch: (_, _) async => _ok('raichu')),
        forceRefresh: true,
      );

      expect(forceFlags, [true]);
    },
  );

  test('un refresco normal de algo vencido pasa forceRefresh: false', () async {
    store['k'] = _entry(_expired);

    await watch(loaderWith(fetch: (_, _) async => _ok('raichu')));

    expect(forceFlags, [false]);
  });

  test(
    'sin red y con caché: sigue mostrando lo guardado y falla con ello',
    () async {
      store['k'] = _entry(_expired);

      expect(await watch(loaderWith()), [
        _cache('pikachu', _expired),
        _failure(const NetworkFailure(), 'pikachu'),
      ]);
      expect(store['k']?.fetchedAt, _expired);
    },
  );

  test('sin red y sin caché: falla de red sin datos', () async {
    expect(await watch(loaderWith()), [_failure(const NetworkFailure())]);
  });

  test('404: no encontrado', () async {
    final emitted = await watch(
      loaderWith(fetch: (_, _) async => throw const NotFoundFailure()),
    );

    expect(emitted, [_failure(const NotFoundFailure())]);
  });

  test(
    'error: un Failure se entrega tal cual y otra excepción es inesperada',
    () async {
      expect(
        await watch(
          loaderWith(fetch: (_, _) async => throw const UnexpectedFailure()),
        ),
        [_failure(const UnexpectedFailure())],
      );
      expect(
        await watch(
          loaderWith(fetch: (_, _) async => throw StateError('boom')),
        ),
        [_failure(const UnexpectedFailure())],
      );
    },
  );

  test('error inesperado con caché: sigue mostrando lo guardado', () async {
    store['k'] = _entry(_expired);

    expect(
      await watch(loaderWith(fetch: (_, _) async => throw StateError('boom'))),
      [
        _cache('pikachu', _expired),
        _failure(const UnexpectedFailure(), 'pikachu'),
      ],
    );
    expect(store['k']?.fetchedAt, _expired);
  });

  test(
    'caché dañada: se borra, se trata como ausente y se consulta sin ETag',
    () async {
      store['k'] = _entry(_fresh, payload: {'name': 42});

      final emitted = await watch(
        loaderWith(fetch: (_, _) async => _ok('raichu')),
      );

      expect(emitted, [_network('raichu')]);
      expect(remoteCalls, [('k', null)]);
      expect(store['k']?.payload, {'name': 'raichu'});
    },
  );

  test('un pedido en curso para la misma clave no se repite', () async {
    final gate = Completer<RemoteResult<String>>();
    final loader = loaderWith(fetch: (_, _) => gate.future);

    final first = watch(loader);
    final second = watch(loader);
    await Future<void>.delayed(Duration.zero);
    gate.complete(_ok('raichu'));

    expect(await first, [_network('raichu')]);
    expect(await second, [_network('raichu')]);
    expect(remoteCalls, hasLength(1));
  });

  test('en web no manda el ETag guardado ni guarda el que llegue', () async {
    store['k'] = _entry(_expired);

    await watch(
      loaderWith(
        isWeb: true,
        fetch: (_, _) async => _ok('raichu', etag: 'W/"new"'),
      ),
    );

    expect(remoteCalls, [('k', null)]);
    expect(store['k']?.etag, isNull);
  });
}
