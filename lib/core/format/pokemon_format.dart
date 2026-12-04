import 'package:intl/intl.dart';

/// Número de Pokédex con ceros a la izquierda: `#025`, `#1025`.
String formatNumber(int id) => '#${id.toString().padLeft(3, '0')}';

/// Nombre a partir del slug de la API: `mr-mime` -> `Mr Mime`.
String displayName(String slug) => slug
    .split('-')
    .where((word) => word.isNotEmpty)
    .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ');

/// Altura desde decímetros, con el separador de [locale]: `4` -> `0,4 m` (es), `0.4 m` (en).
String formatHeight(int decimeters, String locale) =>
    '${NumberFormat('0.0', locale).format(decimeters / 10)} m';

/// Peso desde hectogramos, con el separador de [locale]: `60` -> `6,0 kg` (es).
String formatWeight(int hectograms, String locale) =>
    '${NumberFormat('0.0', locale).format(hectograms / 10)} kg';
