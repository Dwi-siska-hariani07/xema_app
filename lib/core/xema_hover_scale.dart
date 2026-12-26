import 'package:flutter/material.dart';

/// Pembungkus micro-interaction (hover scale + tactile press bounce + cursor tangan)
/// Menggunakan [Listener] agar tidak bentrok dengan [GestureDetector] / [InkWell] / [ElevatedButton] di dalamnya.
class XemaHoverScale extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double hoverScale;
  final double pressScale;
  final bool enableGlow;
  final BorderRadius? glowBorderRadius;

  const XemaHoverScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.hoverScale = 1.05,
    this.pressScale = 0.92,
    this.enableGlow = false,
    this.glowBorderRadius,
  });

  @override
  State<XemaHoverScale> createState() => _XemaHoverScaleState();
}

class _XemaHoverScaleState extends State<XemaHoverScale> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final double targetScale = !widget.enabled
        ? 1.0
        : (_pressed
            ? widget.pressScale
            : (_hovered ? widget.hoverScale : 1.0));

    Widget content = AnimatedScale(
      scale: targetScale,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: widget.child,
    );

    if (widget.enableGlow) {
      content = AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: widget.glowBorderRadius ?? BorderRadius.circular(16),
          boxShadow: widget.enabled && _hovered && !_pressed
              ? const [
                  BoxShadow(
                    color: Color(0x38CA31FF),
                    blurRadius: 14,
                    spreadRadius: 1,
                    offset: Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: content,
      );
    }

    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (mounted && widget.enabled && !_hovered) {
          setState(() => _hovered = true);
        }
      },
      onExit: (_) {
        if (mounted && (_hovered || _pressed)) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (mounted && widget.enabled && !_pressed) {
            setState(() => _pressed = true);
          }
        },
        onPointerUp: (_) {
          if (mounted && _pressed) setState(() => _pressed = false);
        },
        onPointerCancel: (_) {
          if (mounted && _pressed) setState(() => _pressed = false);
        },
        child: content,
      ),
    );
  }
}
