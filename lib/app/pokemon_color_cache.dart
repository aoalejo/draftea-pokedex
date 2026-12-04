import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pokedex/core/color/dominant_color.dart';

/// Calcula el color predominante de una imagen ya cargada.
///
/// Se inyecta para que los tests y los goldens usen un color fijo (D30).
typedef ColorResolver = Future<Color?> Function(ImageProvider image);

/// Memoria por sesión del color de cada Pokémon (D30).
///
/// Calcula una sola vez por id, aunque la tarjeta se construya varias veces.
/// Si el cálculo falla, el resultado es `null` y no se reintenta en la sesión.
class PokemonColorCache {
  PokemonColorCache({ColorResolver? resolver})
    : _resolver = resolver ?? dominantColorOf;

  final ColorResolver _resolver;
  final Map<int, Color?> _colors = <int, Color?>{};
  final Map<int, Future<Color?>> _pending = <int, Future<Color?>>{};

  /// Color ya calculado para [id], o `null` si aún no hay (o no se pudo calcular).
  Color? peek(int id) => _colors[id];

  /// Color de [id], calculado desde [image] la primera vez que se pide.
  Future<Color?> colorFor(int id, ImageProvider image) {
    if (_colors.containsKey(id)) {
      return Future<Color?>.value(_colors[id]);
    }
    return _pending.putIfAbsent(id, () => _resolve(id, image));
  }

  Future<Color?> _resolve(int id, ImageProvider image) async {
    final Stopwatch watch = Stopwatch()..start();
    Color? color;
    try {
      color = await _resolver(image);
    } catch (_) {
      color = null;
    }
    watch.stop();
    if (kDebugMode) {
      debugPrint(
        'color #$id: ${watch.elapsedMicroseconds} µs -> ${color ?? 'sin color'}',
      );
    }
    _colors[id] = color;
    _pending.remove(id);
    return color;
  }
}

/// Lee los píxeles de [image] ya decodificada y calcula su color predominante.
///
/// No vuelve a descargar nada: resuelve el mismo `ImageProvider` que muestra
/// la tarjeta, así que el `ImageCache` de Flutter devuelve la imagen cargada.
Future<Color?> dominantColorOf(ImageProvider image) async {
  final ImageStream stream = image.resolve(const ImageConfiguration());
  final Completer<ui.Image> decoded = Completer<ui.Image>();
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (ImageInfo info, bool synchronousCall) {
      if (!decoded.isCompleted) decoded.complete(info.image.clone());
      stream.removeListener(listener);
    },
    onError: (Object error, StackTrace? stackTrace) {
      if (!decoded.isCompleted) decoded.completeError(error, stackTrace);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);

  // El clon es propio: se libera aunque el ImageCache descarte la original.
  final ui.Image decodedImage = await decoded.future;
  try {
    final ByteData? bytes = await decodedImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (bytes == null) return null;
    return colorPredominante(bytes.buffer.asUint8List());
  } finally {
    decodedImage.dispose();
  }
}
