import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

void main() {
  final fetchedAt = DateTime.utc(2026, 12, 4, 12);

  group('Resource', () {
    test('ResourceData con mismos valores, origen y fecha son iguales', () {
      final a = ResourceData<String>(
        value: 'pikachu',
        source: DataSource.cache,
        fetchedAt: fetchedAt,
      );
      final b = ResourceData<String>(
        value: 'pikachu',
        source: DataSource.cache,
        fetchedAt: fetchedAt,
      );

      expect(a, equals(b));
    });

    test('ResourceData con distinto origen no es igual', () {
      final cache = ResourceData<String>(
        value: 'pikachu',
        source: DataSource.cache,
        fetchedAt: fetchedAt,
      );
      final network = ResourceData<String>(
        value: 'pikachu',
        source: DataSource.network,
        fetchedAt: fetchedAt,
      );

      expect(cache, isNot(equals(network)));
    });

    test('ResourceFailure compara la falla y lo guardado', () {
      const withCache = ResourceFailure<String>(
        failure: NetworkFailure(),
        cached: 'pikachu',
      );
      const sameCache = ResourceFailure<String>(
        failure: NetworkFailure(),
        cached: 'pikachu',
      );
      const withoutCache = ResourceFailure<String>(failure: NetworkFailure());

      expect(withCache, equals(sameCache));
      expect(withCache, isNot(equals(withoutCache)));
    });
  });
}
