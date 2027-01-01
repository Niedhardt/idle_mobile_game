import 'dart:math';

import '../balance.dart';
import 'player_level.dart';
import 'slime_color.dart';
import 'smelter.dart';
import 'upgrade.dart';

/// Everything the player keeps after a defeat.
class Progress {
  Progress();

  /// Reads a save. Values that are missing or out of range are corrected.
  factory Progress.fromJson(Map<String, dynamic> json) {
    int read(Object? value) => value is int ? max(0, value) : 0;
    final progress = Progress()
      ..gold = read(json['gold'])
      ..experience = read(json['experience'])
      ..kills = read(json['kills']);
    final gels = json['gels'];
    for (final color in SlimeColor.values) {
      progress.gels[color] = gels is Map ? read(gels[color.name]) : 0;
    }
    // Saves from before the four gels had one gel, which was green.
    progress.gels[SlimeColor.green] =
        progress.gels[SlimeColor.green]! + read(json['gel']);
    final levels = json['upgrades'];
    for (final upgrade in Upgrade.values) {
      final level = levels is Map ? read(levels[upgrade.name]) : 0;
      final maxLevel = Balance.upgrades[upgrade]!.maxLevel;
      progress._levels[upgrade] = maxLevel == null
          ? level
          : min(level, maxLevel);
    }
    progress.enemyCount = read(json['enemyCount']);
    final smelter = json['smelter'];
    if (smelter is Map<String, dynamic>) {
      progress.smelter = Smelter.fromJson(smelter, gels: progress.gels);
    }
    return progress;
  }

  int gold = 0;

  /// Gel of each slime colour, used by the blacksmith.
  final Map<SlimeColor, int> gels = {
    for (final color in SlimeColor.values) color: 0,
  };

  /// The blacksmith's furnaces and the bars they made.
  late Smelter smelter = Smelter(gels: gels);

  /// All experience ever gained. It never goes down.
  int experience = 0;
  int kills = 0;
  int _enemyCount = 1;
  final Map<Upgrade, int> _levels = {};

  Map<String, dynamic> toJson() => {
    'gold': gold,
    'gels': {for (final c in SlimeColor.values) c.name: gels[c]},
    'experience': experience,
    'kills': kills,
    'enemyCount': enemyCount,
    'upgrades': {for (final u in Upgrade.values) u.name: levelOf(u)},
    'smelter': smelter.toJson(),
  };

  PlayerLevel get playerLevel => PlayerLevel.of(experience);

  int levelOf(Upgrade upgrade) => _levels[upgrade] ?? 0;

  /// What the character has with [upgrade] at [level]: damage, attacks per
  /// second, health, targets or maximum enemies.
  static double valueAt(Upgrade upgrade, int level) {
    final added = Balance.upgrades[upgrade]!.step * level;
    return switch (upgrade) {
      Upgrade.damage => Balance.characterDamage + added,
      Upgrade.attackSpeed => (1 + added) / Balance.characterAttackInterval,
      Upgrade.health => Balance.characterHealth + added,
      Upgrade.targets => Balance.characterTargets + added,
      Upgrade.maxEnemies => Balance.enemyCount + added,
    };
  }

  double valueOf(Upgrade upgrade) => valueAt(upgrade, levelOf(upgrade));

  int get maxEnemies => valueOf(Upgrade.maxEnemies).round();

  /// How many enemies the player has chosen to face.
  int get enemyCount => _enemyCount;
  set enemyCount(int count) => _enemyCount = count.clamp(1, maxEnemies);

  /// As many as the character can hit at once.
  int get suggestedEnemyCount =>
      min(valueOf(Upgrade.targets).round(), maxEnemies);

  /// The price of the next level, or null when there is none.
  int? costOf(Upgrade upgrade) {
    final stats = Balance.upgrades[upgrade]!;
    final level = levelOf(upgrade);
    if (stats.maxLevel != null && level >= stats.maxLevel!) {
      return null;
    }
    return (stats.cost * pow(stats.costGrowth, level)).round();
  }

  bool canBuy(Upgrade upgrade) {
    final cost = costOf(upgrade);
    return cost != null && gold >= cost;
  }

  /// Returns whether the player could afford it.
  bool buy(Upgrade upgrade) {
    if (!canBuy(upgrade)) {
      return false;
    }
    gold -= costOf(upgrade)!;
    _levels[upgrade] = levelOf(upgrade) + 1;
    return true;
  }

  /// Adds the drops of a killed enemy. Returns the gold, which is often 0.
  int collectDrops(SlimeColor color, Random random) {
    final stats = Balance.slimes[color]!;
    kills++;
    gels[color] = gels[color]! + stats.gel;
    experience += stats.experience;
    final dropsGold =
        kills <= Balance.guaranteedGoldKills ||
        random.nextDouble() < Balance.goldChance;
    final dropped = dropsGold ? stats.gold : 0;
    gold += dropped;
    return dropped;
  }
}
