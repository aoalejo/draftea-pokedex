import 'package:dio/dio.dart';

import 'connection_monitor.dart';

/// Avisa al [ConnectionMonitor] según el resultado de cada consulta (D14).
///
/// Una respuesta aceptada (2xx o 304) cuenta como red disponible. Un timeout o
/// un error de conexión cuenta como falla de red. Un 404 o un 500 no dicen
/// nada sobre la red, así que no cambian el estado.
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
    if (_isNetworkFailure(err.type)) _monitor.reportNetworkFailure();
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
