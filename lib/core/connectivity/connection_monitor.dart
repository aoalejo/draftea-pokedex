import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Junta las dos señales de red de D14: lo que ve el plugin y el resultado de
/// las consultas, que reporta el `ConnectionInterceptor`.
///
/// Al iniciar consulta el plugin una vez (FR-015: la franja tiene que saber si
/// hay red aunque no se haga ninguna consulta). Después, una falla de red pasa
/// a `offline` y una respuesta a `online`.
/// [changes] solo emite cuando el valor cambia, sin repetidos.
class ConnectionMonitor {
  ConnectionMonitor({
    required Stream<List<ConnectivityResult>> connectivity,
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
  }) : _changes = StreamController<bool>.broadcast() {
    _subscription = connectivity.listen(_onPluginResults);
    (checkConnectivity ?? _defaultCheck)().then(
      _onPluginResults,
      onError: (_) {},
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

  /// Una consulta respondió: el servidor se alcanzó, así que hay red.
  void reportSuccessfulResponse() => _set(true);

  /// Corta la escucha del plugin y cierra [changes].
  Future<void> dispose() async {
    await _subscription.cancel();
    await _changes.close();
  }

  void _onPluginResults(List<ConnectivityResult> results) =>
      _set(results.any((r) => r != ConnectivityResult.none));

  void _set(bool isOnline) {
    if (isOnline == _isOnline) return;
    _isOnline = isOnline;
    _changes.add(isOnline);
  }
}

Future<List<ConnectivityResult>> _defaultCheck() =>
    Connectivity().checkConnectivity();
