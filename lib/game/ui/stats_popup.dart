import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/upgrade.dart';
import 'popup.dart';

/// All of the player's stats, opened by tapping the player level.
class StatsPopup extends StatefulWidget {
  const StatsPopup({super.key, required this.game});

  static const String id = 'stats';

  final IdleGame game;

  @override
  State<StatsPopup> createState() => _StatsPopupState();
}

class _StatsPopupState extends State<StatsPopup> with Refreshing<StatsPopup> {
  @override
  Widget build(BuildContext context) {
    return Popup(
      id: StatsPopup.id,
      title: 'Stats',
      onClose: () => widget.game.overlays.remove(StatsPopup.id),
      children: [
        for (final (title, stats) in statsOf(widget.game)) ...[
          _Heading(title),
          for (final stat in stats) _StatRow(stat),
        ],
      ],
    );
  }
}

/// One stat: its name, its value as shown, and a key for tests.
typedef Stat = ({String key, String name, String value});

/// The stats in groups, each with a title. The transmutationist and mine
/// groups show once they are unlocked.
List<(String, List<Stat>)> statsOf(IdleGame game) {
  final progress = game.progress;
  final battle = game.battle;
  final level = progress.playerLevel;
  final attacksPerSecond = 1 / battle.attackInterval;
  Stat stat(String key, String name, String value) =>
      (key: key, name: name, value: value);
  return [
    (
      'Player',
      [
        stat('level', 'Level', 'Lv ${level.level}'),
        stat(
          'experience',
          'Experience',
          '${formatAmount(level.experience)} / ${formatAmount(level.needed)}',
        ),
        stat(
          'total-experience',
          'Total experience',
          formatAmount(progress.experience),
        ),
      ],
    ),
    (
      'Battle',
      [
        stat('damage', 'Damage', formatStat(battle.damage)),
        stat(
          'attack-speed',
          'Attack speed',
          '${attacksPerSecond.toStringAsFixed(2)}/s',
        ),
        stat(
          'damage-per-second',
          'Damage per second',
          formatStat(battle.damage * attacksPerSecond),
        ),
        stat(
          'critical-chance',
          'Critical hit chance',
          formatPercent(battle.critChance),
        ),
        stat(
          'critical-damage',
          'Critical hit damage',
          formatMultiplier(Balance.criticalDamage),
        ),
        stat('health', 'Health', formatStat(battle.maxHealth)),
        stat(
          'regeneration',
          'Regeneration',
          '${formatStat(battle.regeneration * battle.maxHealth)}/s',
        ),
        stat('targets', 'Targets', '${battle.targets}'),
        stat('enemies', 'Enemies per wave', '${battle.enemyCount}'),
      ],
    ),
    (
      'Finger',
      [
        stat('finger-damage', 'Finger damage', formatStat(battle.fingerDamage)),
        stat(
          'finger-share',
          'Share of damage',
          formatPercent(battle.fingerShare),
        ),
        stat(
          'finger-size',
          'Finger size',
          formatStat(progress.heroValueOf(HeroUpgrade.fingerSize)),
        ),
      ],
    ),
    (
      'Drops',
      [
        stat('gold-chance', 'Gold chance', formatPercent(Balance.goldChance)),
        stat(
          'gold-bonus',
          'Gold',
          formatMultiplier(progress.heroValueOf(HeroUpgrade.gold)),
        ),
        stat(
          'materials-bonus',
          'Materials',
          formatMultiplier(progress.heroValueOf(HeroUpgrade.materials)),
        ),
      ],
    ),
    if (level.level >= Balance.transmutationistLevel)
      (
        'Transmutationist',
        [
          stat(
            'transmuting-speed',
            'Transmuting speed',
            formatMultiplier(progress.transmuter.speed),
          ),
          stat('circles', 'Circles', '${progress.circleCount}'),
          stat('orbs', 'Orbs unlocked', '${progress.unlockedOrbs}'),
        ],
      ),
    if (level.level >= Balance.mineLevel)
      (
        'Mine',
        [
          stat('miners', 'Miners', '${progress.minerCount}'),
          stat(
            'digging-speed',
            'Digging speed',
            formatMultiplier(progress.mine.speed),
          ),
          stat('depths', 'Depths unlocked', '${progress.unlockedDepths}'),
        ],
      ),
    if (level.level >= Balance.mineLevel)
      (
        'Blacksmith',
        [
          stat('forges', 'Forges', '${progress.forgeCount}'),
          stat(
            'smelting-speed',
            'Smelting speed',
            formatMultiplier(progress.forge.speed),
          ),
          stat(
            'pickaxe',
            'Pickaxe digging',
            formatMultiplier(progress.smithingValueOf(SmithingUpgrade.pickaxe)),
          ),
          stat(
            'lanterns',
            'Lanterns',
            '${progress.smithingLevelOf(SmithingUpgrade.lantern)}',
          ),
          stat(
            'weapon',
            'Sword damage',
            formatMultiplier(progress.smithingValueOf(SmithingUpgrade.weapon)),
          ),
          stat(
            'armour',
            'Armour health',
            formatMultiplier(progress.smithingValueOf(SmithingUpgrade.armour)),
          ),
        ],
      ),
    (
      'Record',
      [
        stat('stage', 'Stage', '${battle.level}'),
        stat(
          'highest-stage',
          'Highest stage this run',
          '${battle.highestLevel}',
        ),
        stat('kills', 'Slimes defeated', formatAmount(progress.kills)),
      ],
    ),
  ];
}

/// Small values keep one decimal, such as 1.5, so small upgrades show.
String formatStat(double value) {
  if (value >= 100) {
    return formatAmount(value);
  }
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

/// Such as 15%, or 2.5% when it is not whole.
String formatPercent(double share) => '${formatStat(share * 100)}%';

/// Such as x1.12.
String formatMultiplier(double value) => 'x${value.toStringAsFixed(2)}';

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 2),
      child: Text(
        title,
        style: const TextStyle(color: softInk, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.stat);

  final Stat stat;

  @override
  Widget build(BuildContext context) {
    return PopupRow(
      child: Row(
        children: [
          Expanded(child: FitText(stat.name, style: const TextStyle())),
          const SizedBox(width: 6),
          FitText(
            key: ValueKey('stat-${stat.key}'),
            stat.value,
            alignment: Alignment.centerRight,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
