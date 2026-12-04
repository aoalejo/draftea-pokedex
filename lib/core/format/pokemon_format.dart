import 'package:intl/intl.dart';

final NumberFormat _oneDecimal = NumberFormat('0.0', 'es_AR');

/// Número de Pokédex con ceros a la izquierda: `#025`, `#1025`.
String formatNumber(int id) => '#${id.toString().padLeft(3, '0')}';

/// Nombre a partir del slug de la API: `mr-mime` -> `Mr Mime`.
String displayName(String slug) => slug
    .split('-')
    .where((word) => word.isNotEmpty)
    .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ');

/// Altura desde decímetros: `4` -> `0,4 m`.
String formatHeight(int decimeters) =>
    '${_oneDecimal.format(decimeters / 10)} m';

/// Peso desde hectogramos: `60` -> `6,0 kg`.
String formatWeight(int hectograms) =>
    '${_oneDecimal.format(hectograms / 10)} kg';
