import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/color/dominant_color.dart';

const Color _fire = Color(0xFFE62829);
const Color _electric = Color(0xFFFAC000);
const Color _dark = Color(0xFF50413F);
const Color _water = Color(0xFF2980EF);

Uint8List _buffer(List<(List<int>, int)> runs) {
  return Uint8List.fromList(<int>[
    for (final (List<int> pixel, int count) in runs)
      for (var i = 0; i < count; i++) ...pixel,
  ]);
}

List<int> _px(Color color, [int alpha = 255]) {
  final int argb = color.toARGB32();
  return [(argb >> 16) & 0xff, (argb >> 8) & 0xff, argb & 0xff, alpha];
}

void main() {
  group('colorPredominante', () {
    test('devuelve null si todos los píxeles son transparentes', () {
      final Uint8List buffer = _buffer([(_px(_fire, 0), 16)]);

      expect(colorPredominante(buffer), isNull);
    });

    test('devuelve null con un buffer vacío', () {
      expect(colorPredominante(Uint8List(0)), isNull);
    });

    test('ignora alfa menor a 200 y cuenta alfa 200', () {
      final Uint8List buffer = _buffer([
        (_px(_fire, 199), 10),
        (_px(_water, 200), 1),
      ]);

      expect(colorPredominante(buffer), const Color(0xFF2980EF));
    });

    test('devuelve el color de un solo tono dominante', () {
      final Uint8List buffer = _buffer([(_px(_fire), 12)]);

      expect(colorPredominante(buffer), const Color(0xFFE62829));
    });

    test('elige la cubeta más poblada', () {
      final Uint8List buffer = _buffer([(_px(_fire), 5), (_px(_water), 6)]);

      expect(colorPredominante(buffer), const Color(0xFF2980EF));
    });

    test('promedia los píxeles de una misma cubeta', () {
      final Uint8List buffer = _buffer([
        (<int>[200, 0, 0, 255], 1),
        (<int>[230, 0, 0, 255], 1),
      ]);

      expect(colorPredominante(buffer), const Color(0xFFD70000));
    });

    test('devuelve null si todo es blanco', () {
      final Uint8List buffer = _buffer([
        (<int>[255, 255, 255, 255], 9),
      ]);

      expect(colorPredominante(buffer), isNull);
    });

    test('devuelve null si todo es casi blanco (luminancia mayor a 0,9)', () {
      final Uint8List buffer = _buffer([
        (<int>[250, 250, 250, 255], 9),
      ]);

      expect(colorPredominante(buffer), isNull);
    });

    test('devuelve null si todo es negro', () {
      final Uint8List buffer = _buffer([
        (<int>[0, 0, 0, 255], 9),
      ]);

      expect(colorPredominante(buffer), isNull);
    });
  });

  group('onColorFor', () {
    test('Fuego: texto negro con contraste AA', () {
      expect(onColorFor(_fire), Colors.black);
      expect(contrastRatio(_fire, Colors.black), greaterThanOrEqualTo(4.5));
    });

    test('Eléctrico: texto negro', () {
      expect(onColorFor(_electric), Colors.black);
    });

    test('Siniestro: texto blanco', () {
      expect(onColorFor(_dark), Colors.white);
    });

    test('Agua: texto negro con contraste AA', () {
      expect(onColorFor(_water), Colors.black);
      expect(contrastRatio(_water, Colors.black), greaterThanOrEqualTo(4.5));
    });
  });

  group('contrastRatio', () {
    test('negro sobre blanco da 21', () {
      expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
    });

    test('no depende del orden de los colores', () {
      expect(
        contrastRatio(_fire, Colors.white),
        contrastRatio(Colors.white, _fire),
      );
    });
  });
}
