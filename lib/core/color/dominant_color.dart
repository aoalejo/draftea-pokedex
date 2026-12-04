import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

const int _bucketCount = 36;
const int _bucketDegrees = 10;
const int _minAlpha = 200;
const double _maxLuminance = 0.9;
const double _minLuminance = 0.05;

/// Color predominante de un buffer RGBA de 8 bits (4 bytes por píxel).
///
/// Ignora los píxeles con alfa menor a 200 y los casi blancos o casi negros
/// (luminancia mayor a 0,9 o menor a 0,05). Agrupa el resto por tono en 36
/// cubetas de 10° y devuelve el promedio de RGB de la cubeta más poblada.
/// Devuelve `null` si no queda ningún píxel.
Color? colorPredominante(Uint8List rgba) {
  final List<int> counts = List<int>.filled(_bucketCount, 0);
  final List<int> sumRed = List<int>.filled(_bucketCount, 0);
  final List<int> sumGreen = List<int>.filled(_bucketCount, 0);
  final List<int> sumBlue = List<int>.filled(_bucketCount, 0);

  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final int red = rgba[i];
    final int green = rgba[i + 1];
    final int blue = rgba[i + 2];
    final int alpha = rgba[i + 3];
    if (alpha < _minAlpha) {
      continue;
    }
    final double luminance = Color.fromARGB(
      255,
      red,
      green,
      blue,
    ).computeLuminance();
    if (luminance > _maxLuminance || luminance < _minLuminance) {
      continue;
    }
    final int bucket = _hueBucket(red, green, blue);
    counts[bucket]++;
    sumRed[bucket] += red;
    sumGreen[bucket] += green;
    sumBlue[bucket] += blue;
  }

  var best = -1;
  var bestCount = 0;
  for (var bucket = 0; bucket < _bucketCount; bucket++) {
    if (counts[bucket] > bestCount) {
      best = bucket;
      bestCount = counts[bucket];
    }
  }
  if (best == -1) {
    return null;
  }

  return Color.fromARGB(
    255,
    (sumRed[best] / bestCount).round(),
    (sumGreen[best] / bestCount).round(),
    (sumBlue[best] / bestCount).round(),
  );
}

/// Blanco o negro, el que tenga mayor contraste WCAG con [background].
Color onColorFor(Color background) {
  final double contrastWithWhite = contrastRatio(background, Colors.white);
  final double contrastWithBlack = contrastRatio(background, Colors.black);
  return contrastWithWhite >= contrastWithBlack ? Colors.white : Colors.black;
}

/// Razón de contraste WCAG entre dos colores, entre 1 y 21.
double contrastRatio(Color a, Color b) {
  final double luminanceA = a.computeLuminance();
  final double luminanceB = b.computeLuminance();
  final double lighter = math.max(luminanceA, luminanceB);
  final double darker = math.min(luminanceA, luminanceB);
  return (lighter + 0.05) / (darker + 0.05);
}

int _hueBucket(int red, int green, int blue) {
  final int maxChannel = math.max(red, math.max(green, blue));
  final int minChannel = math.min(red, math.min(green, blue));
  final int delta = maxChannel - minChannel;

  var hue = 0.0;
  if (delta != 0) {
    if (maxChannel == red) {
      hue = 60 * (((green - blue) / delta) % 6);
    } else if (maxChannel == green) {
      hue = 60 * ((blue - red) / delta + 2);
    } else {
      hue = 60 * ((red - green) / delta + 4);
    }
  }
  if (hue < 0) {
    hue += 360;
  }
  return math.min(hue ~/ _bucketDegrees, _bucketCount - 1);
}
