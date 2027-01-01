import 'dart:math';

import '../balance.dart';
import 'battle.dart';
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
    final blacksmith = json['blacksmith'];
    for (final upgrade in BlacksmithUpgrade.values) {
      final level = blacksmith is Map ? read(blacksmith[upgrade.name]) : 0;
      progress._blacksmithLevels[upgrade] = min(
        level,
        Balance.blacksmithUpgrades[upgrade]!.length,
      );
    }
    final hero = json['hero'];
    for (final upgrade in HeroUpgrade.values) {
      final level = hero is Map ? read(hero[upgrade.name]) : 0;
      progress._heroLevels[upgrade] = min(level, heroMaxLevel);
    }
    final smelter = json['smelter'];
    if (smelter is Map<String, dynamic>) {
      progress.smelter = Smelter.fromJson(
        smelter,
        gels: progress.gels,
        furnaces: progress.furnaceCount,
        unlockedBars: progress.unlockedBars,
      );
    }
    progress._applySmelter();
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
  final Map<BlacksmithUpgrade, int> _blacksmithLevels = {};
  final Map<HeroUpgrade, int> _heroLevels = {};

  /// Hero upgrades stop when the price has gone through every colour of bar.
  static final int heroMaxLevel =
      Balance.heroLevelsPerColour * SlimeColor.values.length;

  Map<String, dynamic> toJson() => {
    'gold': gold,
    'gels': {for (final c in SlimeColor.values) c.name: gels[c]},
    'experience': experience,
    'kills': kills,
    'enemyCount': enemyCount,
    'upgrades': {for (final u in Upgrade.values) u.name: levelOf(u)},
    'blacksmith': {
      for (final u in BlacksmithUpgrade.values) u.name: blacksmithLevelOf(u),
    },
    'hero': {for (final u in HeroUpgrade.values) u.name: heroLevelOf(u)},
    'smelter': smelter.toJson(),
  };

  PlayerLevel get playerLevel => PlayerLevel.of(experience);

  /// Gives [battle] the character's upgraded stats. A new number of enemies
  /// starts with the next wave.
  void applyTo(Battle battle) {
    // Choosing the number of enemies is left out for now, so it always
    // follows the suggestion.
    enemyCount = suggestedEnemyCount;
    battle
      ..damage = valueOf(Upgrade.damage) * heroValueOf(HeroUpgrade.damage)
      ..fingerShare = heroValueOf(HeroUpgrade.fingerDamage)
      ..attackInterval = 1 / valueOf(Upgrade.attackSpeed)
      ..targets = valueOf(Upgrade.targets).round()
      ..enemyCount = enemyCount;
    final maxHealth = valueOf(Upgrade.health) * heroValueOf(HeroUpgrade.health);
    if (battle.phase != BattlePhase.defeated) {
      battle.health = min(
        maxHealth,
        battle.health + maxHealth - battle.maxHealth,
      );
    }
    battle.maxHealth = maxHealth;
  }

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
    _dropGel(color, stats.gel, random);
    for (final weaker in SlimeColor.values.take(color.index)) {
      _dropGel(weaker, Balance.weakerGel, random);
    }
    experience += stats.experience;
    final dropsGold =
        kills <= Balance.guaranteedGoldKills ||
        random.nextDouble() < Balance.goldChance;
    final droppedGold = dropsGold
        ? (stats.gold * heroValueOf(HeroUpgrade.gold)).round()
        : 0;
    gold += droppedGold;
    return droppedGold;
  }

  /// Adds [amount] gel of [color], with the hero's gel upgrade.
  void _dropGel(SlimeColor color, int amount, Random random) {
    // More gel than a whole number gives the rest as a chance of one more.
    final gel = amount * heroValueOf(HeroUpgrade.gel);
    var dropped = gel.floor();
    if (gel > dropped && random.nextDouble() < gel - dropped) {
      dropped++;
    }
    gels[color] = gels[color]! + dropped;
  }

  // The blacksmith's upgrades.

  int blacksmithLevelOf(BlacksmithUpgrade upgrade) =>
      _blacksmithLevels[upgrade] ?? 0;

  /// The price of the next level, or null when there is none.
  Cost? blacksmithCostOf(BlacksmithUpgrade upgrade) {
    final costs = Balance.blacksmithUpgrades[upgrade]!;
    final level = blacksmithLevelOf(upgrade);
    return level < costs.length ? costs[level] : null;
  }

  /// Returns whether the player could afford it.
  bool buyBlacksmith(BlacksmithUpgrade upgrade) {
    final cost = blacksmithCostOf(upgrade);
    if (cost == null || !canPay(cost)) {
      return false;
    }
    _pay(cost);
    _blacksmithLevels[upgrade] = blacksmithLevelOf(upgrade) + 1;
    _applySmelter();
    return true;
  }

  /// How many times faster than at the start the furnaces smelt.
  static double smeltingSpeedAt(int level) =>
      1 + Balance.smeltingSpeedStep * level;

  int get furnaceCount =>
      Balance.startingFurnaces + blacksmithLevelOf(BlacksmithUpgrade.furnaces);

  /// How many colours of bar can be smelted, starting with green.
  int get unlockedBars => 1 + blacksmithLevelOf(BlacksmithUpgrade.nextBar);

  void _applySmelter() {
    smelter
      ..unlockedBars = unlockedBars
      ..speed = smeltingSpeedAt(
        blacksmithLevelOf(BlacksmithUpgrade.smeltingSpeed),
      )
      ..furnaceCount = furnaceCount;
  }

  // The hero's upgrades.

  int heroLevelOf(HeroUpgrade upgrade) => _heroLevels[upgrade] ?? 0;

  /// What [upgrade] gives at [level]: a multiplier for damage, health, gold
  /// and gel, the finger's share of the damage, or the finger's reach.
  static double heroValueAt(HeroUpgrade upgrade, int level) {
    final added = Balance.heroUpgradeSteps[upgrade]! * level;
    return switch (upgrade) {
      HeroUpgrade.fingerDamage => Balance.fingerDamageShare + added,
      HeroUpgrade.fingerSize => Balance.fingerRadius + added,
      _ => 1 + added,
    };
  }

  double heroValueOf(HeroUpgrade upgrade) =>
      heroValueAt(upgrade, heroLevelOf(upgrade));

  /// The price of the next level, or null when there is none.
  Cost? heroCostOf(HeroUpgrade upgrade) {
    final level = heroLevelOf(upgrade);
    if (level >= heroMaxLevel) {
      return null;
    }
    final color = SlimeColor.values[level ~/ Balance.heroLevelsPerColour];
    final amount =
        Balance.heroUpgradeCosts[upgrade]! *
        pow(Balance.heroUpgradeCostGrowth, level % Balance.heroLevelsPerColour);
    return Cost.bars(color, amount.round());
  }

  /// Returns whether the player could afford it.
  bool buyHero(HeroUpgrade upgrade) {
    final cost = heroCostOf(upgrade);
    if (cost == null || !canPay(cost)) {
      return false;
    }
    _pay(cost);
    _heroLevels[upgrade] = heroLevelOf(upgrade) + 1;
    return true;
  }

  // Paying with gel or bars.

  int amountOf(Resource resource, SlimeColor color) => switch (resource) {
    Resource.gel => gels[color]!,
    Resource.bar => smelter.bars[color]!,
  };

  bool canPay(Cost cost) => amountOf(cost.resource, cost.color) >= cost.amount;

  void _pay(Cost cost) {
    final store = cost.resource == Resource.gel ? gels : smelter.bars;
    store[cost.color] = store[cost.color]! - cost.amount;
  }
}
