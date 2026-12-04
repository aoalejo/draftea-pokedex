/// Cortes de ancho de D6 (Material 3), en píxeles lógicos.
///
/// Son los únicos números de layout por ancho: las pantallas los usan en vez de
/// repetir valores sueltos.
abstract final class Breakpoints {
  /// Por debajo, una columna de tarjetas; desde acá, grilla (FR-020).
  static const double compact = 600;

  /// Desde acá, el detalle pasa a dos columnas (FR-021, T044).
  static const double medium = 840;

  /// Ancho máximo del contenido; por encima se centra (FR-022).
  static const double maxContentWidth = 1200;
}
