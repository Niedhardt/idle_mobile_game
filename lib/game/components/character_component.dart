import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../model/battle.dart';
import 'pixel_art.dart';

class CharacterComponent extends PositionComponent {
  CharacterComponent(this.battle, {super.position})
    : super(
        size: Vector2(
          characterArt.width * _pixel,
          characterArt.height * _pixel,
        ),
        anchor: Anchor.bottomCenter,
      );

  static const double _pixel = 5;
  static const double _swingTime = 0.25;
  static const double _flashTime = 0.1;

  static const Map<String, Color> _palette = {
    'h': Color(0xFF7A4A2B),
    's': Color(0xFFFFD9B3),
    'e': Color(0xFF2E2A3B),
    'c': Color(0xFFFF9EB0),
    't': Color(0xFF3FA39B),
    'b': Color(0xFF5B3A24),
    'p': Color(0xFF4A5578),
    'k': Color(0xFF3A2A20),
  };
  static const Map<String, Color> _swordPalette = {
    'i': Color(0xFF8E9BB3),
    'l': Color(0xFFE9F1FA),
    'g': Color(0xFFE0B040),
    'h': Color(0xFF5B3A24),
  };

  final Battle battle;
  double _swing = 0;
  double _flash = 0;

  void showAttack() => _swing = _swingTime;

  void showHit() => _flash = _flashTime;

  @override
  void update(double dt) {
    super.update(dt);
    _swing = max(0, _swing - dt);
    _flash = max(0, _flash - dt);
  }

  @override
  void render(Canvas canvas) {
    final tint = _flash > 0 ? const Color(0xFFFFFFFF) : null;
    final swing = sin(_swing / _swingTime * pi);
    canvas.save();
    if (battle.phase == BattlePhase.defeated) {
      // Lie down around the middle of the body.
      canvas.translate(width / 2, height * 0.75);
      canvas.rotate(-pi / 2);
      canvas.translate(-width / 2, -height / 2);
    }
    canvas.translate(0, -swing * 12);
    characterArt.render(canvas, _pixel, _palette, tint: tint);

    // The sword turns around the hand on the right.
    canvas.translate(width - _pixel, _pixel * 9.5);
    canvas.rotate(0.8 - swing * 0.9);
    canvas.translate(
      -swordArt.width * _pixel / 2,
      -(swordArt.height - 1) * _pixel,
    );
    swordArt.render(canvas, _pixel, _swordPalette, tint: tint);
    canvas.restore();
  }
}
