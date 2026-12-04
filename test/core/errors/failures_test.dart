import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/errors/failures.dart';

void main() {
  group('Failure', () {
    test('dos fallas del mismo tipo son iguales', () {
      expect(const NetworkFailure(), equals(const NetworkFailure()));
      expect(const NotFoundFailure(), equals(const NotFoundFailure()));
      expect(const UnexpectedFailure(), equals(const UnexpectedFailure()));
    });

    test('fallas de distinto tipo no son iguales', () {
      expect(const NetworkFailure(), isNot(equals(const NotFoundFailure())));
      expect(const NotFoundFailure(), isNot(equals(const UnexpectedFailure())));
      expect(const NetworkFailure(), isNot(equals(const UnexpectedFailure())));
    });

    test('el switch sobre Failure es exhaustivo', () {
      const Failure failure = NetworkFailure();
      final String label = switch (failure) {
        NetworkFailure() => 'network',
        NotFoundFailure() => 'not-found',
        UnexpectedFailure() => 'unexpected',
      };
      expect(label, 'network');
    });
  });
}
