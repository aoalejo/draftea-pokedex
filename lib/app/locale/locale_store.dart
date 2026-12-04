import 'package:hive_ce/hive.dart';

/// Dónde se guarda el idioma elegido (D39). Las operaciones no lanzan errores:
/// si el almacenamiento falla, el idioma vale solo para esta sesión (D35).
abstract interface class LocaleStore {
  /// Código de idioma guardado (`es` o `en`), o null si no hay.
  String? read();

  Future<void> write(String languageCode);
}

/// Guarda en memoria: se usa cuando la caja no abre.
class MemoryLocaleStore implements LocaleStore {
  MemoryLocaleStore({String? saved}) : _value = saved;

  String? _value;

  @override
  String? read() => _value;

  @override
  Future<void> write(String languageCode) async {
    _value = languageCode;
  }
}

/// Guarda en la caja `settings_v1` de Hive, con la clave `locale`.
class HiveLocaleStore implements LocaleStore {
  const HiveLocaleStore(this._box);

  static const String boxName = 'settings_v1';
  static const String _key = 'locale';

  final Box<String> _box;

  @override
  String? read() {
    try {
      return _box.get(_key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String languageCode) async {
    try {
      await _box.put(_key, languageCode);
    } catch (_) {
      // Sin escritura, el idioma elegido vale hasta cerrar la app (D35).
    }
  }
}
