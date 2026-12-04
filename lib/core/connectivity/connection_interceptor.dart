import 'package:dio/dio.dart';

import 'connection_monitor.dart';

/// Avisa al [ConnectionMonitor] según el resultado de cada consulta (D14).
///
/// Cualquier respuesta del servidor cuenta como red disponible, también un 404
/// o un 500: el servidor se alcanzó. Un timeout o un error de conexión sin
/// respuesta cuenta como falla de red.
class ConnectionInterceptor extends Interceptor {
  ConnectionInterceptor(this._monitor);

  final ConnectionMonitor _monitor;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _monitor.reportSuccessfulResponse();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      _monitor.reportSuccessfulResponse();
    } else if (_isNetworkFailure(err.type)) {
      _monitor.reportNetworkFailure();
    }
    handler.next(err);
  }
}

bool _isNetworkFailure(DioExceptionType type) => switch (type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout ||
  DioExceptionType.connectionError => true,
  _ => false,
};
