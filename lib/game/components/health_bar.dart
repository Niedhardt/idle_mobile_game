import 'dart:ui';

import 'package:flame/components.dart';

class HealthBar extends PositionComponent {
  HealthBar({required this.fraction, super.position, super.size, super.anchor});

  /// How full the bar is, from 0 to 1.
  final double Function() fraction;

  static final Paint _border = Paint()..color = const Color(0xFF4A3A34);
  static final Paint _empty = Paint()..color = const Color(0xFF9A8878);
  static final Paint _full = Paint()..color = const Color(0xFFE5526A);

  @override
  void render(Canvas canvas) {
    final inner = size.toRect().deflate(2);
    canvas.drawRect(size.toRect(), _border);
    canvas.drawRect(inner, _empty);
    canvas.drawRect(
      Rect.fromLTWH(
        inner.left,
        inner.top,
        inner.width * fraction().clamp(0, 1),
        inner.height,
      ),
      _full,
    );
  }
}
