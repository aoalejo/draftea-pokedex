import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/format/pokemon_format.dart';

void main() {
  group('formatNumber', () {
    test('pads to three digits', () {
      expect(formatNumber(25), '#025');
      expect(formatNumber(1), '#001');
    });

    test('keeps numbers with four digits as they are', () {
      expect(formatNumber(1025), '#1025');
    });
  });

  group('displayName', () {
    test('capitalizes each word and replaces hyphens with spaces', () {
      expect(displayName('mr-mime'), 'Mr Mime');
      expect(displayName('nidoran-f'), 'Nidoran F');
    });

    test('capitalizes a single word', () {
      expect(displayName('pikachu'), 'Pikachu');
    });

    test('ignores empty words left by repeated hyphens', () {
      expect(displayName('ho-oh--x'), 'Ho Oh X');
    });
  });

  group('formatHeight', () {
    test('converts decimeters to meters with one decimal and comma', () {
      expect(formatHeight(4, 'es'), '0,4 m');
      expect(formatHeight(17, 'es'), '1,7 m');
    });

    test('shows a decimal even for whole meters', () {
      expect(formatHeight(20, 'es'), '2,0 m');
    });

    test('uses a point as decimal separator in English', () {
      expect(formatHeight(17, 'en'), '1.7 m');
    });
  });

  group('formatWeight', () {
    test('converts hectograms to kilograms with one decimal and comma', () {
      expect(formatWeight(60, 'es'), '6,0 kg');
      expect(formatWeight(69, 'es'), '6,9 kg');
    });

    test('uses a point as decimal separator in English', () {
      expect(formatWeight(69, 'en'), '6.9 kg');
    });
  });
}
