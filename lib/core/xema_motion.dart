import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Transisi halaman global ala showcase UI modern:
/// layar baru masuk dengan perspektif 3D lembut + slide + fade,
/// sementara layar sebelumnya menyusut halus di latar belakang.
class XemaPageTransitionsBuilder extends PageTransitionsBuilder {
  const XemaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;

    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([enter, exit]),
      builder: (context, childWidget) {
        final e = enter.value;
        final x = exit.value;

        final tiltY = (1.0 - e) * 0.08;
        final scaleIn = 0.96 + (0.04 * e);
        final scaleOut = 1.0 - (0.035 * x);

        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(tiltY);

        return Opacity(
          opacity: e.clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset((1.0 - e) * 0.08, 0),
            child: Transform(
              alignment: Alignment.center,
              transform: transform,
              child: Transform.scale(
                scale: scaleIn * scaleOut,
                child: childWidget,
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Animasi masuk per layout/kartu dengan efek 3D perspective tip-up + pegas halus
/// sehingga setiap elemen terasa "mengangkat" saat muncul.
class XemaEntrance extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  const XemaEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
    this.offsetY = 24,
  });

  @override
  State<XemaEntrance> createState() => _XemaEntranceState();
}

class _XemaEntranceState extends State<XemaEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, childWidget) {
        final t = _curved.value;
        final opacity = t.clamp(0.0, 1.0);
        final translateY = (1.0 - t) * widget.offsetY;
        final rotateX = (1.0 - opacity) * 0.22;
        final scale = 0.94 + (0.06 * t);

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateX(rotateX);

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: matrix,
              child: Transform.scale(
                scale: scale,
                child: childWidget,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Efek kilau cahaya diagonal (sheen beam) yang melintas pelan pada kartu/pill premium.
class XemaShimmerSweep extends StatefulWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final Duration period;
  final double highlightOpacity;

  const XemaShimmerSweep({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.period = const Duration(milliseconds: 3000),
    this.highlightOpacity = 0.28,
  });

  @override
  State<XemaShimmerSweep> createState() => _XemaShimmerSweepState();
}

class _XemaShimmerSweepState extends State<XemaShimmerSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            Positioned.fill(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth.isFinite
                          ? constraints.maxWidth
                          : 320.0;
                      const beamWidth = 76.0;
                      return AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          if (_controller.value > 0.55) {
                            return const SizedBox.shrink();
                          }
                          final t = Curves.easeInOut
                              .transform(_controller.value / 0.55);
                          final dx = -beamWidth -
                              28 +
                              ((width + beamWidth * 2 + 56) * t);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Transform.translate(
                              offset: Offset(dx, 0),
                              child: Transform.rotate(
                                angle: 0.35,
                                child: Container(
                                  width: beamWidth,
                                  height: constraints.maxHeight.isFinite
                                      ? constraints.maxHeight * 1.8
                                      : 260,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(
                                          alpha: widget.highlightOpacity,
                                        ),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gerak mengambang lembut naik-turun + sedikit kemiringan untuk ilustrasi 3D.
class XemaAmbientFloat extends StatefulWidget {
  final Widget child;
  final double verticalAmplitude;
  final double rotationAmplitude;
  final Duration period;

  const XemaAmbientFloat({
    super.key,
    required this.child,
    this.verticalAmplitude = 10.0,
    this.rotationAmplitude = 0.022,
    this.period = const Duration(milliseconds: 3000),
  });

  @override
  State<XemaAmbientFloat> createState() => _XemaAmbientFloatState();
}

class _XemaAmbientFloatState extends State<XemaAmbientFloat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = math.sin(_controller.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, wave * widget.verticalAmplitude),
          child: Transform.rotate(
            angle: wave * widget.rotationAmplitude,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
