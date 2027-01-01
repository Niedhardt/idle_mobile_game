import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import 'pixel_art.dart';

enum ButtonIcon { up, down }

/// An invisible area that can be tapped, over something drawn elsewhere, such
/// as the player level.
class TapArea extends PositionComponent with TapCallbacks {
  TapArea({required this.onPressed, super.position, super.size, super.anchor});

  final void Function() onPressed;

  @override
  void onTapUp(TapUpEvent event) => onPressed();
}

/// A button whose text and state are read every frame.
class GameButton extends PositionComponent with TapCallbacks {
  GameButton({
    required this.onPressed,
    this.label,
    this.icon,
    this.art,
    this.artPalette,
    this.locked,
    this.onLocked,
    this.enabled,
    this.highlighted,
    this.fontSize = 14,
    super.key,
    super.position,
    super.size,
    super.anchor,
  });

  final void Function() onPressed;
  final String Function()? label;
  final ButtonIcon? icon;

  /// Pixel art drawn in the middle. Without [artPalette] it is drawn in ink.
  final PixelArt? art;
  final Map<String, Color>? artPalette;

  /// Returns a short text, such as "Lv 5", while the button is locked, and
  /// null once it is unlocked. A locked button shows a padlock and the text.
  final String? Function()? locked;

  /// Called instead of [onPressed] when a locked button is tapped.
  final void Function()? onLocked;
  final bool Function()? enabled;

  /// Shown in a stronger colour, such as a toggle that is on.
  final bool Function()? highlighted;
  final double fontSize;

  static const Color _ink = Color(0xFF4A3A34);
  static final Paint _border = Paint()..color = _ink;
  static final Paint _normal = Paint()..color = const Color(0xFFFFF3D6);
  static final Paint _strong = Paint()..color = const Color(0xFF8FDCC2);
  static final Paint _pressed = Paint()..color = const Color(0xFFE2D3B0);
  static final Paint _disabled = Paint()..color = const Color(0xFFD9CBB8);

  bool _isPressed = false;

  bool get isEnabled => enabled?.call() ?? true;

  String? get lockText => locked?.call();

  @override
  void onTapDown(TapDownEvent event) => _isPressed = true;

  @override
  void onTapUp(TapUpEvent event) {
    _isPressed = false;
    if (lockText != null) {
      onLocked?.call();
    } else if (isEnabled) {
      onPressed();
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) => _isPressed = false;

  @override
  void render(Canvas canvas) {
    final rect = size.toRect();
    final lock = lockText;
    final Paint fill;
    if (!isEnabled || lock != null) {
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

    final ink = isEnabled && lock == null ? _ink : const Color(0xFF9A8878);
    if (lock != null) {
      _drawLock(canvas, lock, ink);
      return;
    }
    if (art != null) {
      _drawArt(canvas, art!, artPalette ?? {'o': ink}, size.y / 2);
    }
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

  void _drawArt(
    Canvas canvas,
    PixelArt art,
    Map<String, Color> palette,
    double centerY,
  ) {
    const pixel = 2.0;
    canvas
      ..save()
      ..translate(
        ((size.x - art.width * pixel) / 2).roundToDouble(),
        (centerY - art.height * pixel / 2).roundToDouble(),
      );
    art.render(canvas, pixel, palette);
    canvas.restore();
  }

  void _drawLock(Canvas canvas, String text, Color ink) {
    _drawArt(canvas, padlockArt, {'o': ink}, size.y / 2 - 5);
    TextPaint(
      style: TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.bold),
    ).render(
      canvas,
      text,
      Vector2(size.x / 2, size.y / 2 + 9),
      anchor: Anchor.center,
    );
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
