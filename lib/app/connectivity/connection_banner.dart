import 'package:flutter/material.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Franja fija debajo de la barra superior (FR-015, FR-031, D8, V5).
///
/// Es pura: recibe el estado de conectividad, la antigüedad ya formateada y el
/// callback de "Actualizar". Sin red y sin [age] no muestra nada: el aviso solo
/// acompaña datos que se están mostrando.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({
    required this.state,
    required this.onUpdate,
    this.age,
    super.key,
  });

  final ConnectivityState state;

  /// Antigüedad de lo guardado, por ejemplo "hace 3 horas". Null si no hay datos.
  final String? age;

  /// Toca "Actualizar" cuando la red volvió.
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return switch (state) {
      ConnectivityOnline() => const SizedBox.shrink(),
      ConnectivityOffline() when age == null => const SizedBox.shrink(),
      ConnectivityOffline() => _Bar(
        background: scheme.surfaceContainerHighest,
        foreground: scheme.onSurface,
        icon: Icons.cloud_off_outlined,
        text: l10n.offlineBanner(age!),
      ),
      ConnectivityRestored() => _Bar(
        background: scheme.secondaryContainer,
        foreground: scheme.onSecondaryContainer,
        icon: Icons.check_circle_outline,
        text: l10n.connectionRestored,
        action: TextButton(
          onPressed: onUpdate,
          style: TextButton.styleFrom(foregroundColor: scheme.primary),
          child: Text(l10n.update),
        ),
      ),
    };
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.text,
    this.action,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: foreground, fontSize: 14),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
