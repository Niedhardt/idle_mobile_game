import 'dart:ui';

import 'package:flame/components.dart';

import '../model/monster.dart';

/// The ground behind the fight: a meadow for the slimes and a cave for the
/// bats. It follows the kind of monster on the current stage.
class StageBackground extends PositionComponent {
  StageBackground({required this.kind, super.size}) : super(priority: -1);

  /// The kind of monster on the current stage.
  final MonsterKind Function() kind;

  // The battle area, between the top and bottom bars.
  static const double _top = 34;
  static const double _bottom = 594;

  static final Paint _grass = Paint()..color = const Color(0xFFDDEDC2);
  static final Paint _tuft = _pixels(0xFFBCD79B);

  // The cave is kept light, so the dark text over it can be read.
  static final Paint _stone = Paint()..color = const Color(0xFFC3BACF);
  static final Paint _wall = _pixels(0xFFAEA3BD);
  static final Paint _rock = _pixels(0xFF988CA8);
  static final Paint _pebble = _pixels(0xFFA99EB8);
  static final Paint _crystal = _pixels(0xFF8FDCC2);
  static final Paint _crystalShine = _pixels(0xFFD6F7EC);

  static Paint _pixels(int color) => Paint()
    ..color = Color(color)
    ..isAntiAlias = false;

  @override
  void render(Canvas canvas) {
    switch (kind()) {
      case MonsterKind.slime:
        _renderMeadow(canvas);
      case MonsterKind.bat:
        _renderCave(canvas);
    }
  }

  void _renderMeadow(Canvas canvas) {
    canvas.drawRect(size.toRect(), _grass);
    var row = 0;
    for (var y = 60.0; y < 580; y += 55, row++) {
      for (var x = row.isEven ? 25.0 : 70.0; x < width; x += 90) {
        canvas.drawRect(Rect.fromLTWH(x, y, 4, 8), _tuft);
        canvas.drawRect(Rect.fromLTWH(x + 4, y + 4, 4, 4), _tuft);
        canvas.drawRect(Rect.fromLTWH(x + 8, y, 4, 8), _tuft);
      }
    }
  }

  /// Stalactites hanging from the dark ceiling, with their x, width and
  /// length.
  static const List<(double, double, double)> _stalactites = [
    (0, 40, 56),
    (52, 24, 32),
    (96, 48, 88),
    (168, 24, 40),
    (204, 40, 64),
    (268, 24, 28),
    (304, 56, 96),
  ];

  /// Rocks on the floor, with their x, y and width.
  static const List<(double, double, double)> _rocks = [
    (20, 300, 32),
    (296, 250, 40),
    (40, 520, 48),
    (270, 540, 36),
  ];

  /// Glowing crystals, with their x and y.
  static const List<(double, double)> _crystals = [
    (60, 200),
    (318, 420),
    (24, 420),
  ];

  void _renderCave(Canvas canvas) {
    canvas.drawRect(size.toRect(), _stone);
    // The ceiling, and stalactites made of steps 4 pixels high.
    canvas.drawRect(const Rect.fromLTWH(0, _top, 360, 16), _wall);
    for (final (x, w, length) in _stalactites) {
      final steps = (length / 8).floor();
      for (var i = 0; i < steps; i++) {
        final inset = (w / 2) * i / steps;
        canvas.drawRect(
          Rect.fromLTWH(
            (x + inset).roundToDouble(),
            _top + 16 + i * 8,
            (w - inset * 2).roundToDouble().clamp(4, w),
            8,
          ),
          _wall,
        );
      }
    }
    // Pebbles in rows, like the grass tufts of the meadow.
    var row = 0;
    for (var y = 150.0; y < _bottom - 20; y += 60, row++) {
      for (var x = row.isEven ? 35.0 : 80.0; x < width; x += 100) {
        canvas.drawRect(Rect.fromLTWH(x, y, 8, 4), _pebble);
        canvas.drawRect(Rect.fromLTWH(x + 12, y + 4, 4, 4), _pebble);
      }
    }
    for (final (x, y, w) in _rocks) {
      canvas.drawRect(Rect.fromLTWH(x + 8, y - 12, w - 16, 4), _rock);
      canvas.drawRect(Rect.fromLTWH(x + 4, y - 8, w - 8, 4), _rock);
      canvas.drawRect(Rect.fromLTWH(x, y - 4, w, 4), _rock);
    }
    for (final (x, y) in _crystals) {
      canvas.drawRect(Rect.fromLTWH(x + 4, y - 20, 4, 20), _crystal);
      canvas.drawRect(Rect.fromLTWH(x, y - 12, 4, 12), _crystal);
      canvas.drawRect(Rect.fromLTWH(x + 8, y - 8, 4, 8), _crystal);
      canvas.drawRect(Rect.fromLTWH(x + 4, y - 16, 4, 4), _crystalShine);
    }
  }
}
