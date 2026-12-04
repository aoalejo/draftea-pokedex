import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Pantalla "Pokémon no encontrado" para rutas desconocidas e ids que no son válidos (FR-024).
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: const Center(child: SingleChildScrollView(child: NotFoundBody())),
    );
  }
}

/// Mensaje de "no encontrado" con el acceso al listado. Sin botón de reintentar.
class NotFoundBody extends StatelessWidget {
  const NotFoundBody({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.search_off, size: 48, color: scheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            l10n.notFoundTitle,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(l10n.notFoundBody, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.go('/'),
            child: Text(l10n.goToList),
          ),
        ],
      ),
    );
  }
}
