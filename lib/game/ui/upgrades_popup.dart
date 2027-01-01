import 'package:flutter/widgets.dart';

import '../format.dart';
import '../idle_game.dart';
import '../model/progress.dart';
import '../model/upgrade.dart';
import 'popup.dart';

/// The list of upgrades, shown over the battle.
class UpgradesPopup extends StatefulWidget {
  const UpgradesPopup({super.key, required this.game});

  static const String id = 'upgrades';

  final IdleGame game;

  @override
  State<UpgradesPopup> createState() => _UpgradesPopupState();
}

class _UpgradesPopupState extends State<UpgradesPopup>
    with Refreshing<UpgradesPopup> {
  @override
  Widget build(BuildContext context) {
    final progress = widget.game.progress;
    return Popup(
      id: UpgradesPopup.id,
      title: 'Upgrades',
      onClose: () => widget.game.overlays.remove(UpgradesPopup.id),
      trailing: FitText(
        '${formatAmount(progress.gold)} gold',
        alignment: Alignment.centerRight,
        style: const TextStyle(color: goldInk, fontWeight: FontWeight.bold),
      ),
      children: [
        for (final upgrade in Upgrade.values)
          _UpgradeRow(
            upgrade: upgrade,
            progress: progress,
            onBuy: () => setState(() => widget.game.buy(upgrade)),
          ),
      ],
    );
  }
}

class _UpgradeRow extends StatelessWidget {
  const _UpgradeRow({
    required this.upgrade,
    required this.progress,
    required this.onBuy,
  });

  final Upgrade upgrade;
  final Progress progress;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final level = progress.levelOf(upgrade);
    final cost = progress.costOf(upgrade);
    final now = formatUpgradeValue(upgrade, Progress.valueAt(upgrade, level));
    final next = cost == null
        ? ''
        : '  »  ${formatUpgradeValue(upgrade, Progress.valueAt(upgrade, level + 1))}';
    return PopupRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '${upgradeNames[upgrade]}  ·  Lv $level',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText('$now$next', style: const TextStyle(color: softInk)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey('buy-${upgrade.name}'),
            label: cost == null ? 'Max' : '${formatAmount(cost)} gold',
            width: 92,
            onTap: progress.canBuy(upgrade) ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

const Map<Upgrade, String> upgradeNames = {
  Upgrade.damage: 'Damage',
  Upgrade.attackSpeed: 'Attack speed',
  Upgrade.health: 'Health',
  Upgrade.targets: 'Targets',
  Upgrade.maxEnemies: 'Max enemies',
};

String formatUpgradeValue(Upgrade upgrade, double value) =>
    upgrade == Upgrade.attackSpeed
    ? '${value.toStringAsFixed(1)}/s'
    : formatAmount(value);
