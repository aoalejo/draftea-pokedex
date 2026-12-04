import 'package:flutter/material.dart';

const double _pulseMinOpacity = 0.45;
const Duration _pulseCycle = Duration(milliseconds: 1400);

/// Esqueleto del detalle en estadísticas y habilidades: barras grises que pulsan.
///
/// Con `MediaQuery.disableAnimations` queda en opacidad 1 y sin animar (FR-032).
class DetailSkeleton extends StatefulWidget {
  const DetailSkeleton({this.statCount = 6, this.abilityCount = 2, super.key});

  final int statCount;
  final int abilityCount;

  @override
  State<DetailSkeleton> createState() => _DetailSkeletonState();
}

class _DetailSkeletonState extends State<DetailSkeleton>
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < widget.statCount; i++)
              _Bar(color: color, height: 14, widthFactor: 1 - i * 0.08),
            const SizedBox(height: 24),
            for (var i = 0; i < widget.abilityCount; i++)
              _Bar(color: color, height: 18, widthFactor: 0.6),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.color,
    required this.height,
    required this.widthFactor,
  });

  final Color color;
  final double height;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        alignment: Alignment.centerLeft,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
  }
}
