import 'dart:ui';

import 'package:flame/components.dart';

/// The ground behind the fight.
class Meadow extends PositionComponent {
  Meadow({super.size}) : super(priority: -1);

  static final Paint _grass = Paint()..color = const Color(0xFFDDEDC2);
  static final Paint _tuft = Paint()
    ..color = const Color(0xFFBCD79B)
    ..isAntiAlias = false;

  @override
  void render(Canvas canvas) {
    canvas.drawRect(size.toRect(), _grass);
    // Only in the battle area, between the controls and the upgrades.
    var row = 0;
    for (var y = 150.0; y < 450; y += 55, row++) {
      for (var x = row.isEven ? 25.0 : 70.0; x < width; x += 90) {
        canvas.drawRect(Rect.fromLTWH(x, y, 4, 8), _tuft);
        canvas.drawRect(Rect.fromLTWH(x + 4, y + 4, 4, 4), _tuft);
        canvas.drawRect(Rect.fromLTWH(x + 8, y, 4, 8), _tuft);
      }
    }
  }
}
