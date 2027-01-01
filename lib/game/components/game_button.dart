import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

enum ButtonIcon { up, down }

/// A button whose text and state are read every frame.
class GameButton extends PositionComponent with TapCallbacks {
  GameButton({
    required this.onPressed,
    this.label,
    this.icon,
    this.enabled,
    this.highlighted,
    this.fontSize = 14,
    super.position,
    super.size,
    super.anchor,
  });

  final void Function() onPressed;
  final String Function()? label;
  final ButtonIcon? icon;
  final bool Function()? enabled;

  /// Shown in a stronger colour, such as a toggle that is on.
  final bool Function()? highlighted;
  final double fontSize;

  static const Color _ink = Color(0xFF2E2A3B);
  static final Paint _border = Paint()..color = _ink;
  static final Paint _normal = Paint()..color = const Color(0xFFFFF3D6);
  static final Paint _strong = Paint()..color = const Color(0xFF8FDCC2);
  static final Paint _pressed = Paint()..color = const Color(0xFFE2D3B0);
  static final Paint _disabled = Paint()..color = const Color(0xFFB9B3C2);

  bool _isPressed = false;

  bool get isEnabled => enabled?.call() ?? true;

  @override
  void onTapDown(TapDownEvent event) => _isPressed = true;

  @override
  void onTapUp(TapUpEvent event) {
    _isPressed = false;
    if (isEnabled) {
      onPressed();
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) => _isPressed = false;

  @override
  void render(Canvas canvas) {
    final rect = size.toRect();
    final Paint fill;
    if (!isEnabled) {
      fill = _disabled;
    } else if (_isPressed) {
      fill = _pressed;
    } else if (highlighted?.call() ?? false) {
      fill = _strong;
    } else {
      fill = _normal;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      _border,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(2), const Radius.circular(4)),
      fill,
    );

    final ink = isEnabled ? _ink : const Color(0xFF6B6478);
    if (icon != null) {
      _drawArrow(canvas, rect, icon!, Paint()..color = ink);
    }
    final text = label?.call();
    if (text != null) {
      TextPaint(
        style: TextStyle(
          color: ink,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ).render(canvas, text, size / 2, anchor: Anchor.center);
    }
  }

  static void _drawArrow(Canvas canvas, Rect rect, ButtonIcon icon, Paint p) {
    final c = rect.center;
    final w = rect.width * 0.22;
    final h = rect.height * 0.18;
    final tip = icon == ButtonIcon.up ? -h : h;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy + tip)
        ..lineTo(c.dx - w, c.dy - tip)
        ..lineTo(c.dx + w, c.dy - tip)
        ..close(),
      p,
    );
  }
}
