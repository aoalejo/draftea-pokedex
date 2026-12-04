import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Adapter de `dio` sin red: responde con lo que devuelve [_handler] y guarda cada pedido.
///
/// El handler puede devolver una [ResponseBody] o lanzar un [DioException] para
/// simular una falla de red o de timeout.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;

  /// Pedidos recibidos, en orden.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

/// Respuesta con cuerpo JSON y los [headers] indicados (en minúsculas).
ResponseBody jsonResponse(
  String body, {
  int status = 200,
  Map<String, String> headers = const {},
}) {
  return ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      for (final entry in headers.entries) entry.key: [entry.value],
    },
  );
}
