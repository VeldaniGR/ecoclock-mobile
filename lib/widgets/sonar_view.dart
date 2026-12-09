// Miniatura de radar/sónar para el modo automático de la APK.
// Es el equivalente en Flutter del SonarWidget de la GUI (PyQt6), con la misma
// paleta Eco'clock: fondo tierra oscura, anillos y barrido verde hoja, pulso oro.

import 'dart:math' as math;

import 'package:flutter/material.dart';

class SonarView extends StatefulWidget {
  const SonarView({super.key, required this.active, this.height = 120});

  /// true: el radar gira y pulsa. false: se queda quieto y atenuado.
  final bool active;
  final double height;

  @override
  State<SonarView> createState() => _SonarViewState();
}

class _SonarViewState extends State<SonarView>
    with SingleTickerProviderStateMixin {
  // Una vuelta de barrido (la GUI da 3,5° cada 33 ms, unos 3,4 s por vuelta).
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant SonarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedOpacity(
        opacity: widget.active ? 1 : 0.5,
        duration: const Duration(milliseconds: 300),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(painter: _SonarPainter(_controller)),
            ),
          ),
        ),
      ),
    );
  }
}

class _SonarPainter extends CustomPainter {
  _SonarPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const Color _bg = Color(0xFF1F1812);
  static const Color _leaf = Color(0xFF6F9A4A);
  static const Color _gold = Color(0xFFC98A2B);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final angle = t * 2 * math.pi;
    // El pulso da 4 ciclos por vuelta de barrido, así el bucle es continuo.
    final pulse = (t * 4) % 1.0;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.42;

    canvas.drawRect(Offset.zero & size, Paint()..color = _bg);

    // Anillos concéntricos: verde hoja con opacidad creciente
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(
        center,
        radius * i / 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = _leaf.withAlpha(40 + i * 15),
      );
    }

    // Pulso expansivo: oro que se desvanece
    canvas.drawCircle(
      center,
      radius * (0.2 + 0.8 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _gold.withAlpha((80 * (1 - pulse)).round()),
    );

    // Barrido rotatorio
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _leaf.withAlpha(200),
    );

    // Centro
    canvas.drawCircle(center, 4, Paint()..color = _leaf);
  }

  @override
  bool shouldRepaint(covariant _SonarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
