// Miniatura de radar/sónar para el modo automático de la APK.
// Es el equivalente en Flutter del SonarWidget de la GUI (PyQt6), con la misma
// paleta Eco'clock: fondo tierra oscura, anillos y barrido verde hoja, pulso oro.
//
// La aguja da aproximadamente una vuelta por tarea enviada: la velocidad se
// ajusta sola al ritmo real de validación (se mide entre tarea y tarea).

import 'dart:math' as math;

import 'package:flutter/material.dart';

class SonarView extends StatefulWidget {
  const SonarView({
    super.key,
    required this.active,
    required this.tasksDone,
    this.title,
    this.height = 120,
  });

  /// true: el radar gira y pulsa. false: se queda quieto y atenuado.
  final bool active;

  /// Tareas enviadas en esta sesión. Cada incremento recalcula la velocidad.
  final int tasksDone;

  /// Texto pequeño con la tarea en curso (null = no se muestra).
  final String? title;
  final double height;

  @override
  State<SonarView> createState() => _SonarViewState();
}

class _SonarViewState extends State<SonarView>
    with SingleTickerProviderStateMixin {
  // Duración de una vuelta mientras aún no hay medidas, y límites razonables.
  static const int _defaultLapMs = 3400;
  static const int _minLapMs = 1500;
  static const int _maxLapMs = 8000;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _defaultLapMs),
  );

  int _lapMs = _defaultLapMs;
  DateTime? _lastTaskAt;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(covariant SonarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _start();
    } else if (!widget.active && oldWidget.active) {
      _stop();
    }
    if (widget.active && widget.tasksDone > oldWidget.tasksDone) {
      _onTaskDone();
    }
  }

  void _start() {
    _lastTaskAt = DateTime.now();
    _controller.repeat(period: Duration(milliseconds: _lapMs));
  }

  void _stop() {
    _controller.stop();
    _lastTaskAt = null;
  }

  /// Ajusta la velocidad al tiempo real entre dos tareas (media con la anterior
  /// para suavizar). La aguja sigue desde donde estaba, sin saltos.
  void _onTaskDone() {
    final now = DateTime.now();
    final last = _lastTaskAt;
    _lastTaskAt = now;
    if (last == null) return;
    final measured =
        now.difference(last).inMilliseconds.clamp(_minLapMs, _maxLapMs).toInt();
    _lapMs = ((_lapMs + measured) / 2).round();
    _controller.repeat(period: Duration(milliseconds: _lapMs));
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
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _SonarPainter(_controller)),
                  ),
                ),
                if (widget.title != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 8,
                    child: Text(
                      widget.title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE8DCC3),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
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
    // Un pulso por vuelta, es decir, uno por tarea enviada.
    final pulse = t;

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
