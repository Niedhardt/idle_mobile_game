import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../model/progress.dart';
import '../model/upgrade.dart';
import 'game_button.dart';

/// One row per upgrade: what it does now, what it will do, and the price.
class UpgradePanel extends PositionComponent {
  UpgradePanel(this.progress, {required this.onBuy, super.position})
    : super(size: Vector2(360, _top + Upgrade.values.length * _rowHeight));

  static const double _top = 8;
  static const double _rowHeight = 32;

  static final TextPaint _name = TextPaint(
    style: const TextStyle(
      color: Color(0xFF2E2A3B),
      fontSize: 14,
      fontWeight: FontWeight.bold,
    ),
  );
  static final TextPaint _value = TextPaint(
    style: const TextStyle(color: Color(0xFF4A4458), fontSize: 14),
  );

  final Progress progress;
  final void Function(Upgrade upgrade) onBuy;

  @override
  void onLoad() {
    for (final (i, upgrade) in Upgrade.values.indexed) {
      add(
        GameButton(
          position: Vector2(252, _top + i * _rowHeight + 3),
          size: Vector2(94, 26),
          label: () {
            final cost = progress.costOf(upgrade);
            return cost == null ? 'Max' : '$cost gold';
          },
          enabled: () => progress.canBuy(upgrade),
          onPressed: () => onBuy(upgrade),
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    for (final (i, upgrade) in Upgrade.values.indexed) {
      final y = _top + i * _rowHeight + _rowHeight / 2;
      _name.render(
        canvas,
        _names[upgrade]!,
        Vector2(14, y),
        anchor: Anchor.centerLeft,
      );
      final level = progress.levelOf(upgrade);
      final now = _format(upgrade, Progress.valueAt(upgrade, level));
      final next = progress.costOf(upgrade) == null
          ? ''
          : '  »  ${_format(upgrade, Progress.valueAt(upgrade, level + 1))}';
      _value.render(
        canvas,
        '$now$next',
        Vector2(128, y),
        anchor: Anchor.centerLeft,
      );
    }
  }

  static const Map<Upgrade, String> _names = {
    Upgrade.damage: 'Damage',
    Upgrade.attackSpeed: 'Attack speed',
    Upgrade.health: 'Health',
    Upgrade.targets: 'Targets',
    Upgrade.maxEnemies: 'Max enemies',
  };

  static String _format(Upgrade upgrade, double value) =>
      upgrade == Upgrade.attackSpeed
      ? '${value.toStringAsFixed(1)}/s'
      : value.round().toString();
}
