import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';

const NetworkImage _image = NetworkImage(
  'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
);

void main() {
  group('PokemonColorCache', () {
    test('calcula una sola vez por id y memoriza el resultado', () async {
      var calls = 0;
      final PokemonColorCache cache = PokemonColorCache(
        resolver: (ImageProvider image) async {
          calls++;
          return const Color(0xFFF8D030);
        },
      );

      final List<Color?> colors = await Future.wait(<Future<Color?>>[
        cache.colorFor(25, _image),
        cache.colorFor(25, _image),
      ]);
      final Color? later = await cache.colorFor(25, _image);

      expect(calls, 1);
      expect(colors, everyElement(const Color(0xFFF8D030)));
      expect(later, const Color(0xFFF8D030));
      expect(cache.peek(25), const Color(0xFFF8D030));
    });

    test('calcula cada id por separado', () async {
      var calls = 0;
      final PokemonColorCache cache = PokemonColorCache(
        resolver: (ImageProvider image) async {
          calls++;
          return const Color(0xFF2980EF);
        },
      );

      await cache.colorFor(1, _image);
      await cache.colorFor(2, _image);

      expect(calls, 2);
    });

    test('peek es null antes de calcular', () {
      final PokemonColorCache cache = PokemonColorCache(
        resolver: (ImageProvider image) async => const Color(0xFF000000),
      );

      expect(cache.peek(25), isNull);
    });

    test('si el cálculo falla, da null y no reintenta en la sesión', () async {
      var calls = 0;
      final PokemonColorCache cache = PokemonColorCache(
        resolver: (ImageProvider image) async {
          calls++;
          throw StateError('sin píxeles');
        },
      );

      expect(await cache.colorFor(25, _image), isNull);
      expect(await cache.colorFor(25, _image), isNull);
      expect(calls, 1);
    });

    test('si el resolver no tiene color, lo memoriza como null', () async {
      var calls = 0;
      final PokemonColorCache cache = PokemonColorCache(
        resolver: (ImageProvider image) async {
          calls++;
          return null;
        },
      );

      await cache.colorFor(25, _image);
      await cache.colorFor(25, _image);

      expect(calls, 1);
      expect(cache.peek(25), isNull);
    });
  });

  testWidgets('dominantColorOf lee los píxeles de una imagen decodificada', (
    tester,
  ) async {
    final Uint8List png = (await tester.runAsync(() async {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 8, 8),
        Paint()..color = const Color(0xFF2980EF),
      );
      final ui.Image picture = await recorder.endRecording().toImage(8, 8);
      final ByteData bytes = (await picture.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      return bytes.buffer.asUint8List();
    }))!;

    final Color? color = await tester.runAsync<Color?>(
      () => dominantColorOf(MemoryImage(png)),
    );

    expect(color, const Color(0xFF2980EF));
  });
}
