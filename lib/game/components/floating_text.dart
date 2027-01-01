import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Text that floats upwards and disappears, such as damage or gold.
class FloatingText extends TextComponent {
  FloatingText(String text, {required Color color, super.position})
    : super(
        text: text,
        anchor: Anchor.center,
        priority: 10,
        textRenderer: TextPaint(
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  double _timeLeft = 0.7;

  @override
  void update(double dt) {
    super.update(dt);
    y -= 45 * dt;
    _timeLeft -= dt;
    if (_timeLeft <= 0) {
      removeFromParent();
    }
  }
}
