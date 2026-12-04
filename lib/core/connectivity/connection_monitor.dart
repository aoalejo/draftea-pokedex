import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Junta las dos señales de red de D14: lo que ve el plugin y el resultado de
/// las consultas, que reporta el `ConnectionInterceptor`.
///
/// Una falla de red pasa a `offline`; una respuesta correcta vuelve a `online`.
/// [changes] solo emite cuando el valor cambia, sin repetidos.
class ConnectionMonitor {
  ConnectionMonitor({required Stream<List<ConnectivityResult>> connectivity})
    : _changes = StreamController<bool>.broadcast() {
    _subscription = connectivity.listen(
      (results) => _set(results.any((r) => r != ConnectivityResult.none)),
    );
  }

  final StreamController<bool> _changes;
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  bool _isOnline = true;

  /// Último estado conocido de la red.
  bool get isOnline => _isOnline;

  /// Cambios de estado de la red, sin repetir el valor ya emitido.
  Stream<bool> get changes => _changes.stream;

  /// Una consulta falló por red (timeout o error de conexión).
  void reportNetworkFailure() => _set(false);

  /// Una consulta respondió bien.
  void reportSuccessfulResponse() => _set(true);

  /// Corta la escucha del plugin y cierra [changes].
  Future<void> dispose() async {
    await _subscription.cancel();
    await _changes.close();
  }

  void _set(bool isOnline) {
    if (isOnline == _isOnline) return;
    _isOnline = isOnline;
    _changes.add(isOnline);
  }
}
