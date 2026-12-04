import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/connectivity/connection_monitor.dart';

/// Estado de la red a nivel app (D8, D14, FR-031).
sealed class ConnectivityState extends Equatable {
  const ConnectivityState();

  @override
  List<Object?> get props => const [];
}

/// Hay red y no se muestra la franja.
final class ConnectivityOnline extends ConnectivityState {
  const ConnectivityOnline();
}

/// Se cortó la red: la franja dice "Sin conexión".
final class ConnectivityOffline extends ConnectivityState {
  const ConnectivityOffline();
}

/// La red volvió: la franja dice "Conexión restablecida" hasta que la persona
/// actualice ([ConnectivityCubit.acknowledge]).
final class ConnectivityRestored extends ConnectivityState {
  const ConnectivityRestored();
}

/// Traduce los cambios del [ConnectionMonitor] a los estados de la franja.
class ConnectivityCubit extends Cubit<ConnectivityState> {
  /// Arranca con el estado que el monitor ya conoce. El stream del monitor no
  /// repite el último valor, así que un Cubit creado tarde no se enteraría.
  ConnectivityCubit({required ConnectionMonitor monitor})
    : super(
        monitor.isOnline
            ? const ConnectivityOnline()
            : const ConnectivityOffline(),
      ) {
    _subscription = monitor.changes.listen(_onNetworkChanged);
  }

  late final StreamSubscription<bool> _subscription;

  /// La persona tocó "Actualizar": de `Restored` pasa a `Online`. En los demás
  /// estados no hace nada.
  void acknowledge() {
    if (state is ConnectivityRestored) emit(const ConnectivityOnline());
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }

  void _onNetworkChanged(bool isOnline) {
    if (isOnline) {
      if (state is ConnectivityOffline) emit(const ConnectivityRestored());
    } else {
      if (state is! ConnectivityOffline) emit(const ConnectivityOffline());
    }
  }
}
