import 'dart:math';

import '../balance.dart';
import 'battle.dart';
import 'game_material.dart';
import 'monster.dart';
import 'player_level.dart';
import 'slime_color.dart';
import 'transmuter.dart';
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
    final materials = json['materials'];
    for (final material in GameMaterial.values) {
      progress.materials[material] = materials is Map
          ? read(materials[material.name])
          : 0;
    }
    // Saves from before version 6 had gel by colour, and the first ones a
    // single gel, which was green.
    final gels = json['gels'];
    for (final material in GameMaterial.values) {
      final gel = gels is Map ? read(gels[material.color.name]) : 0;
      progress.materials[material] = progress.materials[material]! + gel;
    }
    progress.materials[GameMaterial.greenGel] =
        progress.materials[GameMaterial.greenGel]! + read(json['gel']);
    final levels = json['upgrades'];
    for (final upgrade in Upgrade.values) {
      final level = levels is Map ? read(levels[upgrade.name]) : 0;
      final maxLevel = Balance.upgrades[upgrade]!.maxLevel;
      progress._levels[upgrade] = maxLevel == null
          ? level
          : min(level, maxLevel);
    }
    progress.enemyCount = read(json['enemyCount']);
    // Saves from before version 8 had these as the blacksmith's upgrades,
    // with smelting speed and furnaces.
    const oldNames = {
      TransmuteUpgrade.transmutingSpeed: 'smeltingSpeed',
      TransmuteUpgrade.nextColour: 'nextBar',
      TransmuteUpgrade.fewerMaterials: 'fewerMaterials',
      TransmuteUpgrade.circles: 'furnaces',
    };
    final transmutationist = json['transmutationist'];
    final blacksmith = json['blacksmith'];
    for (final upgrade in TransmuteUpgrade.values) {
      // Next colour was called next bar before version 9.
      final level = transmutationist is Map
          ? read(
              transmutationist[upgrade.name] ??
                  transmutationist[oldNames[upgrade]],
            )
          : blacksmith is Map
          ? read(blacksmith[oldNames[upgrade]])
          : 0;
      progress._transmuteLevels[upgrade] = min(
        level,
        Balance.transmuteUpgrades[upgrade]!.length,
      );
    }
    final hero = json['hero'];
    for (final upgrade in HeroUpgrade.values) {
      // The materials upgrade was called gel before version 6.
      final name =
          upgrade == HeroUpgrade.materials &&
              hero is Map &&
              !hero.containsKey(upgrade.name)
          ? 'gel'
          : upgrade.name;
      final level = hero is Map ? read(hero[name]) : 0;
      progress._heroLevels[upgrade] = min(level, heroMaxLevel);
    }
    // Called the smelter before version 8.
    final transmuter = json['transmuter'] ?? json['smelter'];
    if (transmuter is Map<String, dynamic>) {
      progress.transmuter = Transmuter.fromJson(
        transmuter,
        materials: progress.materials,
        circles: progress.circleCount,
        unlockedColours: progress.unlockedColours,
      );
    }
    progress._applyTransmuter();
    return progress;
  }

  int gold = 0;

  /// The materials monsters dropped, used by the transmutationist.
  final Map<GameMaterial, int> materials = {
    for (final material in GameMaterial.values) material: 0,
  };

  /// The transmutationist's circles and the orbs they made.
  late Transmuter transmuter = Transmuter(materials: materials);

  /// All experience ever gained. It never goes down.
  int experience = 0;
  int kills = 0;
  int _enemyCount = 1;
  final Map<Upgrade, int> _levels = {};
  final Map<TransmuteUpgrade, int> _transmuteLevels = {};
  final Map<HeroUpgrade, int> _heroLevels = {};

  /// Hero upgrades stop when the price has gone through every colour of bar.
  static final int heroMaxLevel =
      Balance.heroLevelsPerColour * SlimeColor.values.length;

  Map<String, dynamic> toJson() => {
    'gold': gold,
    'materials': {for (final m in GameMaterial.values) m.name: materials[m]},
    'experience': experience,
    'kills': kills,
    'enemyCount': enemyCount,
    'upgrades': {for (final u in Upgrade.values) u.name: levelOf(u)},
    'transmutationist': {
      for (final u in TransmuteUpgrade.values) u.name: transmuteLevelOf(u),
    },
    'hero': {for (final u in HeroUpgrade.values) u.name: heroLevelOf(u)},
    'transmuter': transmuter.toJson(),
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
  int collectDrops(Monster monster, Random random) {
    final stats = Balance.monsters[monster]!;
    kills++;
    _dropMaterial(stats.material, stats.materials, random);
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

  /// Adds [amount] of [material], with the hero's materials upgrade.
  void _dropMaterial(GameMaterial material, int amount, Random random) {
    // More than a whole number gives the rest as a chance of one more.
    final exact = amount * heroValueOf(HeroUpgrade.materials);
    var dropped = exact.floor();
    if (exact > dropped && random.nextDouble() < exact - dropped) {
      dropped++;
    }
    materials[material] = materials[material]! + dropped;
  }

  // The transmutationist's upgrades.

  int transmuteLevelOf(TransmuteUpgrade upgrade) =>
      _transmuteLevels[upgrade] ?? 0;

  /// The price of the next level, or null when there is none.
  Price? transmuteCostOf(TransmuteUpgrade upgrade) {
    final costs = Balance.transmuteUpgrades[upgrade]!;
    final level = transmuteLevelOf(upgrade);
    return level < costs.length ? costs[level] : null;
  }

  /// Returns whether the player could afford it.
  bool buyTransmute(TransmuteUpgrade upgrade) {
    final cost = transmuteCostOf(upgrade);
    if (cost == null || !canPay(cost)) {
      return false;
    }
    _pay(cost);
    _transmuteLevels[upgrade] = transmuteLevelOf(upgrade) + 1;
    _applyTransmuter();
    return true;
  }

  /// How many times faster than at the start the circles transmute.
  static double transmutingSpeedAt(int level) =>
      1 + Balance.transmutingSpeedStep * level;

  int get circleCount =>
      Balance.startingCircles + transmuteLevelOf(TransmuteUpgrade.circles);

  /// How many colours of orb can be made, starting with green.
  int get unlockedColours => 1 + transmuteLevelOf(TransmuteUpgrade.nextColour);

  /// The share of an orb's materials needed with [level] of the upgrade for
  /// fewer materials.
  static double materialShareAt(int level) =>
      1 - Balance.fewerMaterialsStep * level;

  void _applyTransmuter() {
    transmuter
      ..unlockedColours = unlockedColours
      ..materialShare = materialShareAt(
        transmuteLevelOf(TransmuteUpgrade.fewerMaterials),
      )
      ..speed = transmutingSpeedAt(
        transmuteLevelOf(TransmuteUpgrade.transmutingSpeed),
      )
      ..circleCount = circleCount;
  }

  // The hero's upgrades.

  int heroLevelOf(HeroUpgrade upgrade) => _heroLevels[upgrade] ?? 0;

  /// What [upgrade] gives at [level]: a multiplier for damage, health, gold
  /// and materials, the finger's share of the damage, or the finger's reach.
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
  Price? heroCostOf(HeroUpgrade upgrade) {
    final level = heroLevelOf(upgrade);
    if (level >= heroMaxLevel) {
      return null;
    }
    final color = SlimeColor.values[level ~/ Balance.heroLevelsPerColour];
    final amount =
        Balance.heroUpgradeCosts[upgrade]! *
        pow(Balance.heroUpgradeCostGrowth, level % Balance.heroLevelsPerColour);
    final orbs = amount.round();
    final gel = GameMaterial.values.firstWhere(
      (m) => m.color == color && m.kind == MonsterKind.slime,
    );
    if (color == SlimeColor.green) {
      return [Cost.orbs(gel, orbs)];
    }
    final wing = GameMaterial.values.firstWhere(
      (m) => m.color.index == color.index - 1 && m.kind == MonsterKind.bat,
    );
    return [
      Cost.orbs(gel, orbs),
      Cost.orbs(wing, max(1, (orbs * Balance.heroWingShare).round())),
    ];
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

  // Paying with materials or orbs.

  /// How much the player has of what [cost] asks for.
  int amountOf(Cost cost) => _store(cost)[cost.material]!;

  Map<GameMaterial, int> _store(Cost cost) => switch (cost.resource) {
    Resource.material => materials,
    Resource.orb => transmuter.orbs,
  };

  bool canPay(Price price) =>
      price.every((cost) => amountOf(cost) >= cost.amount);

  void _pay(Price price) {
    for (final cost in price) {
      final store = _store(cost);
      store[cost.material] = store[cost.material]! - cost.amount;
    }
  }
}
