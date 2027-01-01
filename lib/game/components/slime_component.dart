import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../model/battle.dart';
import '../model/slime_color.dart';
import 'health_bar.dart';
import 'pixel_art.dart';

class SlimeComponent extends PositionComponent {
  SlimeComponent(this.enemy, {super.position})
    : super(
        size: Vector2(slimeArt.width * _pixel, slimeArt.height * _pixel),
        anchor: Anchor.bottomCenter,
      );

  static const double _pixel = 4;
  static const double _hopTime = 0.3;
  static const double _flashTime = 0.1;
  static const double _deathTime = 0.25;

  final Enemy enemy;
  late final Map<String, Color> _palette = _paletteFor(enemy.color);

  double _time = 0;
  double _hop = 0;
  double _flash = 0;
  double _death = 0;

  @override
  void onLoad() {
    add(
      HealthBar(
        fraction: () => enemy.health / enemy.maxHealth,
        position: Vector2(width / 2, -8),
        size: Vector2(44, 8),
        anchor: Anchor.bottomCenter,
      ),
    );
  }

  void showHit() => _flash = _flashTime;

  void showAttack() => _hop = _hopTime;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    _flash = max(0, _flash - dt);
    _hop = max(0, _hop - dt);
    if (!enemy.isAlive) {
      _death += dt;
      if (_death >= _deathTime) {
        removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    // Squash and stretch from the bottom, so the slime stays on the ground.
    final wobble = sin(_time * 5) * 0.05;
    final melt = min(1.0, _death / _deathTime);
    final hop = sin(_hop / _hopTime * pi) * 14;
    canvas.save();
    canvas.translate(width / 2, height + hop);
    canvas.scale(1 + wobble + melt * 0.3, (1 - wobble) * (1 - melt));
    canvas.translate(-width / 2, -height);
    slimeArt.render(
      canvas,
      _pixel,
      _palette,
      tint: _flash > 0 ? const Color(0xFFFFFFFF) : null,
    );
    canvas.restore();
  }

  static Map<String, Color> _paletteFor(SlimeColor color) {
    final (outline, body, highlight) = switch (color) {
      SlimeColor.green => (0xFF2F6B3A, 0xFF6CC75A, 0xFFC4F0A8),
      SlimeColor.blue => (0xFF2B4C8C, 0xFF5AA2EE, 0xFFBDE0FF),
      SlimeColor.red => (0xFF8C2B3C, 0xFFEE6464, 0xFFFFC4B8),
      SlimeColor.purple => (0xFF55307F, 0xFFA570DE, 0xFFE2C6FF),
    };
    return {
      'o': Color(outline),
      'b': Color(body),
      'l': Color(highlight),
      'm': Color(outline),
      'e': const Color(0xFF2E2A3B),
      'w': const Color(0xFFFFFFFF),
      'c': const Color(0xFFFF9EB0),
    };
  }
}
