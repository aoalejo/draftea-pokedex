import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Valor máximo de una estadística base; la barra se llena en proporción a este.
const int maxBaseStat = 255;

/// Duración de la animación de cada barra, y desfase entre una barra y la siguiente.
const int _barDurationMs = 600;
const int _barStaggerMs = 60;

/// Texto localizado de una estadística base.
String statLabel(AppLocalizations l10n, StatKind kind) => switch (kind) {
  StatKind.hp => l10n.statHp,
  StatKind.attack => l10n.statAttack,
  StatKind.defense => l10n.statDefense,
  StatKind.specialAttack => l10n.statSpecialAttack,
  StatKind.specialDefense => l10n.statSpecialDefense,
  StatKind.speed => l10n.statSpeed,
};

/// Sección "Estadísticas base": una barra de un solo color por estadística, con el valor al lado.
///
/// Al aparecer, cada barra se llena de 0 a su valor en 600 ms (ease-out), con 60 ms
/// de desfase entre una y la siguiente. Con `MediaQuery.disableAnimations` aparecen llenas.
class StatBars extends StatefulWidget {
  const StatBars({required this.stats, required this.color, super.key});

  final List<BaseStat> stats;

  /// Color de las barras: el de la cabecera del detalle.
  final Color color;

  @override
  State<StatBars> createState() => _StatBarsState();
}

class _StatBarsState extends State<StatBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          _barDurationMs + _barStaggerMs * math.max(0, widget.stats.length - 1),
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Avance de la barra [index], de 0 a 1: su tramo de la animación con ease-out.
  double _progress(int index) {
    final double total = _controller.duration!.inMilliseconds.toDouble();
    final double begin = _barStaggerMs * index / total;
    final double end = (_barStaggerMs * index + _barDurationMs) / total;
    return Interval(
      begin,
      end,
      curve: Curves.easeOut,
    ).transform(_controller.value);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.sectionStats, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final (int index, BaseStat stat) in widget.stats.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) => Row(
                  children: <Widget>[
                    // En columnas angostas (horizontal en teléfonos chicos) la etiqueta
                    // se encoge para que el valor y la barra no desborden la fila (SC-006).
                    SizedBox(
                      width: math.min(130, box.maxWidth * 0.4),
                      child: Text(
                        statLabel(l10n, stat.kind),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (BuildContext context, Widget? child) =>
                              LinearProgressIndicator(
                                minHeight: 8,
                                value:
                                    _progress(index) * stat.value / maxBaseStat,
                                color: widget.color,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                              ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: math.min(44, box.maxWidth * 0.25),
                      child: Text(
                        '${stat.value}',
                        textAlign: TextAlign.end,
                        style: rubik(
                          theme.textTheme.titleSmall ?? const TextStyle(),
                          weight: 500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
