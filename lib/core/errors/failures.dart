import 'package:equatable/equatable.dart';

/// Errores tipados que la capa de datos devuelve y la UI traduce a mensajes.
sealed class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => const [];
}

/// Sin red, timeout o conexión cortada.
final class NetworkFailure extends Failure {
  const NetworkFailure();
}

/// 404, o un id inválido en la ruta.
final class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// Cualquier otro status, o JSON que no cumple el contrato.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure();
}
