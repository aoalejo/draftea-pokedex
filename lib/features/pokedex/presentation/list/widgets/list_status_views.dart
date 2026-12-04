import 'package:flutter/material.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/type_pills_loader.dart';
import 'package:pokedex/l10n/app_localizations.dart';

const double _pulseMinOpacity = 0.45;
const Duration _pulseCycle = Duration(milliseconds: 1400);

/// Esqueleto de la carga inicial: filas grises que pulsan de opacidad 1 a 0,45.
///
/// Con `MediaQuery.disableAnimations` queda en opacidad 1 y sin animar (FR-032).
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({this.itemCount = 6, super.key});

  final int itemCount;

  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton>
    with SingleTickerProviderStateMixin {
  // Un ciclo completo (ida y vuelta) dura _pulseCycle, por eso se reparte en dos mitades.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _pulseCycle ~/ 2,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 1,
    end: _pulseMinOpacity,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return FadeTransition(
      opacity: _opacity,
      child: Column(
        children: <Widget>[
          for (var i = 0; i < widget.itemCount; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Error sin datos: mensaje en lenguaje llano y botón para reintentar (FR-007).
class ListErrorView extends StatelessWidget {
  const ListErrorView({
    required this.failure,
    required this.onRetry,
    super.key,
  });

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool isNetwork = switch (failure) {
      NetworkFailure() => true,
      NotFoundFailure() || UnexpectedFailure() => false,
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              isNetwork ? Icons.wifi_off : Icons.error_outline,
              size: 48,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              isNetwork
                  ? l10n.errorNoConnectionTitle
                  : l10n.errorUnexpectedTitle,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isNetwork ? l10n.errorNoConnectionBody : l10n.errorUnexpectedBody,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}

/// Listado vacío, sin Pokémon para mostrar.
class ListEmptyView extends StatelessWidget {
  const ListEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.emptyTitle,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Pie del listado cuando ya no hay más páginas.
class EndOfListFooter extends StatelessWidget {
  const EndOfListFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Text(
        l10n.endOfList,
        textAlign: TextAlign.center,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
    );
  }
}

/// Pie cuando falla la carga de la página siguiente: lo cargado sigue visible.
class LoadMoreFailedFooter extends StatelessWidget {
  const LoadMoreFailedFooter({
    required this.failure,
    required this.onRetry,
    super.key,
  });

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool isNetwork = failure is NetworkFailure;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            // Sin excludeSemantics ni MergeSemantics: el texto queda como nodo propio
            // en la semántica (V15/semántica). liveRegion lo anuncia al aparecer.
            child: Semantics(
              liveRegion: true,
              child: Text(
                isNetwork ? l10n.loadMoreOffline : l10n.loadMoreFailed,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// Pie de "cargando más": las píldoras de tipos que rebotan (D40).
class LoadingMoreBar extends StatelessWidget {
  const LoadingMoreBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: TypePillsLoader()),
      ),
    );
  }
}
