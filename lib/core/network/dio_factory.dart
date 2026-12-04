import 'package:dio/dio.dart';

/// Base de la PokéAPI (contracts/pokeapi.md).
const String pokeApiBaseUrl = 'https://pokeapi.co/api/v2/';

const Duration _connectTimeout = Duration(seconds: 10);
const Duration _receiveTimeout = Duration(seconds: 15);

/// Crea el cliente HTTP único de la app, con los timeouts de D6.
///
/// Los [interceptors] se agregan en el orden recibido. Un 304 no es un error:
/// lo resuelve el repositorio con la caché.
Dio createDio({List<Interceptor> interceptors = const []}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: pokeApiBaseUrl,
      connectTimeout: _connectTimeout,
      receiveTimeout: _receiveTimeout,
      validateStatus: _isAcceptedStatus,
    ),
  );
  dio.interceptors.addAll(interceptors);
  return dio;
}

bool _isAcceptedStatus(int? status) {
  if (status == null) return false;
  return (status >= 200 && status < 300) || status == 304;
}
