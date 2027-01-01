import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Transisi halaman global yang halus dan ringan di GPU:
/// layar baru meluncur masuk dengan geseran horizontal natural + fade lembut,
/// sementara layar sebelumnya bergeser tipis ke kiri (parallax).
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

    final enterSlide = Tween<Offset>(
      begin: const Offset(0.18, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    final enterFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      ),
    );

    final exitParallax = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.06, 0.0),
    ).animate(
      CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeInOutCubic,
      ),
    );

    return SlideTransition(
      position: exitParallax,
      child: SlideTransition(
        position: enterSlide,
        child: FadeTransition(
          opacity: enterFade,
          child: child,
        ),
      ),
    );
  }
}

/// Animasi masuk elemen layar yang halus tanpa efek 3D kaku.
class XemaEntrance extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  const XemaEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 340),
    this.offsetY = 14,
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
      curve: Curves.easeOutCubic,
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
    return FadeTransition(
      opacity: _curved,
      child: AnimatedBuilder(
        animation: _curved,
        builder: (context, childWidget) {
          final translateY = (1.0 - _curved.value) * widget.offsetY;
          return Transform.translate(
            offset: Offset(0, translateY),
            child: childWidget,
          );
        },
        child: widget.child,
      ),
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
