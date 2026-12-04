import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_header.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/type_pill.dart';
import 'package:pokedex/l10n/app_localizations.dart';

const int _pillCount = 3;

/// Rebote: ciclo de 900 ms, cada píldora 15 % del ciclo detrás de la anterior,
/// en el aire el 40 % de su tramo, saltando 8 px.
const Duration _cycle = Duration(milliseconds: 900);
const double _stagger = 0.15;
const double _bounceWindow = 0.4;
const double _bounceHeight = 8;

/// Tres tipos distintos, al azar. Los tipos desconocidos no entran.
List<PokemonType> pickPokemonTypes(math.Random random) {
  final List<PokemonType> pool = <PokemonType>[
    for (final PokemonType type in PokemonType.values)
      if (type != PokemonType.unknown) type,
  ]..shuffle(random);
  return pool.take(_pillCount).toList();
}

/// Indicador de "cargando más": tres píldoras de tipos distintos que rebotan en
/// secuencia. Con `MediaQuery.disableAnimations` quedan quietas (D40).
class TypePillsLoader extends StatefulWidget {
  const TypePillsLoader({this.random, super.key});

  /// Fuente del azar para elegir los tipos. Por defecto, `Random()`; en tests se fija.
  final math.Random? random;

  @override
  State<TypePillsLoader> createState() => _TypePillsLoaderState();
}

class _TypePillsLoaderState extends State<TypePillsLoader>
    with SingleTickerProviderStateMixin {
  late final List<PokemonType> _types = pickPokemonTypes(
    widget.random ?? math.Random(),
  );
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycle,
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Altura del salto de la píldora [index] en el instante [t] del ciclo (0 a 1).
  static double _lift(double t, int index) {
    final double phase = ((t - index * _stagger) % 1 + 1) % 1;
    if (phase >= _bounceWindow) return 0;
    return math.sin(phase / _bounceWindow * math.pi) * _bounceHeight;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Semantics(
      label: l10n.loadingMore,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (int index, PokemonType type) in _types.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) =>
                      Transform.translate(
                        offset: Offset(0, -_lift(_controller.value, index)),
                        child: child,
                      ),
                  child: TypePill(type: type, label: typeLabel(l10n, type)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
