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

  static const double _pixel = 4;
  static const double _swingTime = 0.25;
  static const double _flashTime = 0.1;
  static const double _blinkTime = 0.15;

  static const Map<String, Color> _palette = {
    'o': Color(0xFF4A3A34),
    'f': Color(0xFFFFC864),
    'd': Color(0xFFF29A3A),
    'w': Color(0xFFFFF6E6),
    'p': Color(0xFFFF8FA0),
    'e': Color(0xFF4A3A34),
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': Color(0xFF4A3A34),
  };
  static const Map<String, Color> _swordPalette = {
    'i': Color(0xFF8E9BB3),
    'l': Color(0xFFE9F1FA),
    'g': Color(0xFFE0B040),
    'h': Color(0xFF5B3A24),
  };

  final Battle battle;
  final Random _random = Random();
  double _time = 0;
  double _swing = 0;
  double _flash = 0;
  double _blink = 0;
  double _nextBlink = 2;

  void showAttack() => _swing = _swingTime;

  void showHit() => _flash = _flashTime;

  @override
  void update(double dt) {
    super.update(dt);
    _swing = max(0, _swing - dt);
    _flash = max(0, _flash - dt);
    _time += dt;
    _blink = max(0, _blink - dt);
    _nextBlink -= dt;
    if (_nextBlink <= 0) {
      _blink = _blinkTime;
      _nextBlink = 2 + _random.nextDouble() * 3;
    }
  }

  @override
  void render(Canvas canvas) {
    final tint = _flash > 0 ? const Color(0xFFFFFFFF) : null;
    final swing = sin(_swing / _swingTime * pi);
    final defeated = battle.phase == BattlePhase.defeated;
    canvas.save();
    if (defeated) {
      // Lie down around the middle of the body.
      canvas.translate(width / 2, height * 0.75);
      canvas.rotate(-pi / 2);
      canvas.translate(-width / 2, -height / 2);
    }
    canvas.translate(0, -swing * 12);

    // Breathes gently, squashing from the bottom so it stays on the ground.
    final breath = defeated ? 0.0 : sin(_time * 2.5) * 0.025;
    canvas.save();
    canvas.translate(width / 2, height);
    canvas.scale(1 - breath, 1 + breath);
    canvas.translate(-width / 2, -height);
    final art = defeated || _blink > 0 ? characterBlinkArt : characterArt;
    art.render(canvas, _pixel, _palette, tint: tint);
    canvas.restore();

    // The sword turns around the hand on the right.
    canvas.translate(width - _pixel * 3, _pixel * 15);
    canvas.rotate(0.8 - swing * 0.9);
    canvas.translate(
      -swordArt.width * _pixel / 2,
      -(swordArt.height - 1) * _pixel,
    );
    swordArt.render(canvas, _pixel, _swordPalette, tint: tint);
    canvas.restore();
  }
}
