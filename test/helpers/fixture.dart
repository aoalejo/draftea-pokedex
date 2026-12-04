import 'dart:io';

/// Lee un fixture de `test/fixtures/` como texto. Los tests corren desde la
/// raíz del paquete, así que la ruta es relativa a ella.
String fixture(String name) {
  return File('test/fixtures/$name').readAsStringSync();
}
