import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Registra cada respuesta de red y acumula bytes y respuestas 304, para medir
/// el ahorro de datos del README (SC-002, SC-003).
///
/// Solo imprime en modo debug (D18). Los contadores se mantienen siempre.
class NetworkLogInterceptor extends Interceptor {
  int _totalBytes = 0;
  int _notModifiedCount = 0;

  /// Bytes del cuerpo de todas las respuestas vistas.
  int get totalBytes => _totalBytes;

  /// Cantidad de respuestas 304 vistas.
  int get notModifiedCount => _notModifiedCount;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final status = response.statusCode ?? 0;
    final bytes = _bodyBytes(response);

    _totalBytes += bytes;
    if (status == 304) _notModifiedCount++;

    if (kDebugMode) {
      final request = response.requestOptions;
      debugPrint(
        '[net] ${request.method} ${request.uri.path} -> $status ($bytes B)',
      );
    }
    handler.next(response);
  }

  /// Usa `Content-Length` si la respuesta lo trae. Si no, mide el cuerpo ya
  /// decodificado: en web el header puede no ser legible por CORS.
  int _bodyBytes(Response<dynamic> response) {
    final declared = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (declared != null) return declared;

    final data = response.data;
    if (data == null) return 0;
    if (data is String) return utf8.encode(data).length;
    if (data is List<int>) return data.length;
    return utf8.encode(jsonEncode(data)).length;
  }
}
