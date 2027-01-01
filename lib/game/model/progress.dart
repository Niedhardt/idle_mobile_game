import 'dart:math';

import '../balance.dart';
import 'battle.dart';
import 'forge.dart';
import 'game_material.dart';
import 'mine.dart';
import 'monster.dart';
import 'ore.dart';
import 'player_level.dart';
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
      TransmuteUpgrade.nextOrb: 'nextBar',
      TransmuteUpgrade.fewerMaterials: 'fewerMaterials',
      TransmuteUpgrade.circles: 'furnaces',
    };
    final transmutationist = json['transmutationist'];
    final blacksmith = json['blacksmith'];
    for (final upgrade in TransmuteUpgrade.values) {
      // Next orb was called next bar before version 9, and next colour in
      // version 9.
      final level = transmutationist is Map
          ? read(
              transmutationist[upgrade.name] ??
                  (upgrade == TransmuteUpgrade.nextOrb
                      ? transmutationist['nextColour']
                      : null) ??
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
        unlockedOrbs: progress.unlockedOrbs,
      );
    }
    progress._applyTransmuter();
    // The forge uses the orbs, so it comes after the transmuter.
    final mining = json['mining'];
    for (final upgrade in MiningUpgrade.values) {
      final level = mining is Map ? read(mining[upgrade.name]) : 0;
      progress._miningLevels[upgrade] = min(level, miningMaxLevel(upgrade));
    }
    final mineHero = json['mineHero'];
    for (final upgrade in MineHeroUpgrade.values) {
      final level = mineHero is Map ? read(mineHero[upgrade.name]) : 0;
      progress._mineHeroLevels[upgrade] = min(level, mineHeroMaxLevel);
    }
    final mine = json['mine'];
    if (mine is Map<String, dynamic>) {
      progress.mine = Mine.fromJson(
        mine,
        miners: progress.minerCount,
        unlockedDepths: progress.unlockedDepths,
      );
    }
    // Called smithing, because old saves used "blacksmith" for what is now
    // the transmutationist.
    final smithing = json['smithing'];
    for (final upgrade in SmithingUpgrade.values) {
      final level = smithing is Map ? read(smithing[upgrade.name]) : 0;
      progress._smithingLevels[upgrade] = min(level, smithingMaxLevel(upgrade));
    }
    final forge = json['forge'];
    if (forge is Map<String, dynamic>) {
      progress.forge = Forge.fromJson(
        forge,
        ores: progress.mine.ores,
        orbs: progress.transmuter.orbs,
        forges: progress.forgeCount,
        unlockedBars: progress.unlockedBars,
      );
    }
    progress._applyMine();
    return progress;
  }

  int gold = 0;

  /// The materials monsters dropped, used by the transmutationist.
  final Map<GameMaterial, int> materials = {
    for (final material in GameMaterial.values) material: 0,
  };

  /// The transmutationist's circles and the orbs they made.
  late Transmuter transmuter = Transmuter(materials: materials);

  /// The miners and the ore they dug.
  late Mine mine = Mine();

  /// The blacksmith's forges and the bars they made.
  late Forge forge = Forge(ores: mine.ores, orbs: transmuter.orbs);

  /// All experience ever gained. It never goes down.
  int experience = 0;
  int kills = 0;
  int _enemyCount = 1;
  final Map<Upgrade, int> _levels = {};
  final Map<TransmuteUpgrade, int> _transmuteLevels = {};
  final Map<HeroUpgrade, int> _heroLevels = {};
  final Map<MiningUpgrade, int> _miningLevels = {};
  final Map<MineHeroUpgrade, int> _mineHeroLevels = {};
  final Map<SmithingUpgrade, int> _smithingLevels = {};

  /// Hero upgrades stop when the price has gone through every colour of bar.
  static final int heroMaxLevel =
      Balance.heroLevelsPerOrb * GameMaterial.values.length;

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
    'mining': {for (final u in MiningUpgrade.values) u.name: miningLevelOf(u)},
    'mineHero': {
      for (final u in MineHeroUpgrade.values) u.name: mineHeroLevelOf(u),
    },
    'mine': mine.toJson(),
    'smithing': {
      for (final u in SmithingUpgrade.values) u.name: smithingLevelOf(u),
    },
    'forge': forge.toJson(),
  };

  PlayerLevel get playerLevel => PlayerLevel.of(experience);

  /// Gives [battle] the character's upgraded stats. A new number of enemies
  /// starts with the next wave.
  void applyTo(Battle battle) {
    // Choosing the number of enemies is left out for now, so it always
    // follows the suggestion.
    enemyCount = suggestedEnemyCount;
    battle
      ..damage =
          valueOf(Upgrade.damage) *
          heroValueOf(HeroUpgrade.damage) *
          smithingValueOf(SmithingUpgrade.weapon)
      ..fingerShare = heroValueOf(HeroUpgrade.fingerDamage)
      ..attackInterval =
          1 /
          (valueOf(Upgrade.attackSpeed) *
              mineHeroValueOf(MineHeroUpgrade.attackSpeed))
      ..critChance = mineHeroValueOf(MineHeroUpgrade.criticalHits)
      ..regeneration = mineHeroValueOf(MineHeroUpgrade.regeneration)
      ..targets = valueOf(Upgrade.targets).round()
      ..enemyCount = enemyCount;
    final maxHealth =
        valueOf(Upgrade.health) *
        heroValueOf(HeroUpgrade.health) *
        smithingValueOf(SmithingUpgrade.armour);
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

  /// How many orbs can be made, in the order of [GameMaterial], starting
  /// with green gel.
  int get unlockedOrbs => 1 + transmuteLevelOf(TransmuteUpgrade.nextOrb);

  /// The share of an orb's materials needed with [level] of the upgrade for
  /// fewer materials.
  static double materialShareAt(int level) =>
      1 - Balance.fewerMaterialsStep * level;

  void _applyTransmuter() {
    transmuter
      ..unlockedOrbs = unlockedOrbs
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
    final orb = GameMaterial.values[level ~/ Balance.heroLevelsPerOrb];
    final amount =
        Balance.heroUpgradeCosts[upgrade]! *
        pow(Balance.heroUpgradeCostGrowth, level % Balance.heroLevelsPerOrb);
    return [Cost.orbs(orb, amount.round())];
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

  // The mine's upgrades.

  int miningLevelOf(MiningUpgrade upgrade) => _miningLevels[upgrade] ?? 0;

  /// The highest level of [upgrade].
  static int miningMaxLevel(MiningUpgrade upgrade) => switch (upgrade) {
    MiningUpgrade.miners => Balance.minerCosts.length,
    MiningUpgrade.diggingSpeed || MiningUpgrade.richVeins =>
      Balance.miningCosts[upgrade]!.levelsPerOre * Ore.values.length,
    MiningUpgrade.nextDepth => Mine.depthCount - 1,
  };

  /// The price of the next level, or null when there is none.
  Price? miningCostOf(MiningUpgrade upgrade) {
    final level = miningLevelOf(upgrade);
    if (level >= miningMaxLevel(upgrade)) {
      return null;
    }
    if (upgrade == MiningUpgrade.miners) {
      return Balance.minerCosts[level];
    }
    final cost = Balance.miningCosts[upgrade]!;
    final amount = cost.first * pow(cost.growth, level % cost.levelsPerOre);
    return [Cost.ore(Ore.values[level ~/ cost.levelsPerOre], amount.round())];
  }

  /// The lantern the next depth needs and the player does not have, or null.
  /// The first depth of each ore after copper needs the lantern made of the
  /// ore before it.
  Ore? get lanternNeeded {
    if (unlockedDepths >= Mine.depthCount) {
      return null;
    }
    final lanterns = smithingLevelOf(SmithingUpgrade.lantern);
    return Mine.oreAt(unlockedDepths).index > lanterns
        ? Ore.values[lanterns]
        : null;
  }

  /// Returns whether the player could afford it.
  bool buyMining(MiningUpgrade upgrade) {
    final cost = miningCostOf(upgrade);
    if (cost == null ||
        !canPay(cost) ||
        (upgrade == MiningUpgrade.nextDepth && lanternNeeded != null)) {
      return false;
    }
    _pay(cost);
    _miningLevels[upgrade] = miningLevelOf(upgrade) + 1;
    _applyMine();
    return true;
  }

  int get minerCount =>
      Balance.startingMiners + miningLevelOf(MiningUpgrade.miners);

  /// How many depths can be mined, from the top.
  int get unlockedDepths => 1 + miningLevelOf(MiningUpgrade.nextDepth);

  /// How many times faster than at the start the miners dig.
  static double diggingSpeedAt(int level) =>
      1 + Balance.diggingSpeedStep * level;

  /// Average seconds between rich veins with [level] of the upgrade.
  static double veinIntervalAt(int level) =>
      Balance.veinInterval / (1 + Balance.veinStep * level);

  void _applyMine() {
    mine
      ..unlockedDepths = unlockedDepths
      ..minerCount = minerCount
      ..speed =
          diggingSpeedAt(miningLevelOf(MiningUpgrade.diggingSpeed)) *
          smithingValueOf(SmithingUpgrade.pickaxe)
      ..veinInterval = veinIntervalAt(miningLevelOf(MiningUpgrade.richVeins));
    forge
      ..unlockedBars = unlockedBars
      ..forgeCount = forgeCount
      ..speed = smithingValueOf(SmithingUpgrade.smeltingSpeed);
  }

  // The blacksmith's upgrades, paid with bars.

  int smithingLevelOf(SmithingUpgrade upgrade) => _smithingLevels[upgrade] ?? 0;

  /// The highest level of [upgrade].
  static int smithingMaxLevel(SmithingUpgrade upgrade) => switch (upgrade) {
    SmithingUpgrade.forges => Balance.forgeCosts.length,
    SmithingUpgrade.lantern => Ore.values.length - 1,
    _ => Balance.smithingCosts[upgrade]!.levelsPerOre * Ore.values.length,
  };

  /// What [upgrade] gives at [level]: a multiplier for smelting, digging,
  /// damage or health, or the number of forges or lanterns.
  static double smithingValueAt(SmithingUpgrade upgrade, int level) {
    final added = Balance.smithingSteps[upgrade]! * level;
    return switch (upgrade) {
      SmithingUpgrade.forges => Balance.startingForges + added,
      SmithingUpgrade.lantern => added,
      _ => 1 + added,
    };
  }

  double smithingValueOf(SmithingUpgrade upgrade) =>
      smithingValueAt(upgrade, smithingLevelOf(upgrade));

  /// The price of the next level, or null when there is none.
  Price? smithingCostOf(SmithingUpgrade upgrade) {
    final level = smithingLevelOf(upgrade);
    if (level >= smithingMaxLevel(upgrade)) {
      return null;
    }
    if (upgrade == SmithingUpgrade.forges) {
      return Balance.forgeCosts[level];
    }
    final cost = Balance.smithingCosts[upgrade]!;
    final amount = cost.first * pow(cost.growth, level % cost.levelsPerOre);
    return [Cost.bars(Ore.values[level ~/ cost.levelsPerOre], amount.round())];
  }

  /// Returns whether the player could afford it.
  bool buySmithing(SmithingUpgrade upgrade) {
    final cost = smithingCostOf(upgrade);
    if (cost == null || !canPay(cost)) {
      return false;
    }
    _pay(cost);
    _smithingLevels[upgrade] = smithingLevelOf(upgrade) + 1;
    _applyMine();
    return true;
  }

  int get forgeCount => smithingValueOf(SmithingUpgrade.forges).round();

  /// Bars of the ores the mine has reached can be made.
  int get unlockedBars => mine.deepestOre.index + 1;

  /// Gives the reward of [event], which the player just won, and takes it
  /// off the waiting list.
  MineReward finishEvent(MineEvent event, Random random) {
    mine.finish(event);
    switch (event) {
      case MineEvent.gemCave:
        final amount = mine.hauledOre(Balance.gems * Balance.gemHauls);
        mine.addOre(amount);
        return MineReward(ore: mine.deepestOre, amount: amount);
      case MineEvent.lostKitten:
        mine.addKitten();
        return const MineReward(kittenSeconds: Balance.kittenSeconds);
      case MineEvent.treasureCart:
        if (random.nextBool()) {
          final orb = GameMaterial.values[unlockedOrbs - 1];
          transmuter.orbs[orb] = transmuter.orbs[orb]! + Balance.treasureOrbs;
          return MineReward(orb: orb, amount: Balance.treasureOrbs);
        }
        final level = playerLevel.level;
        final amount = Balance.treasureGoldPerLevel * level * level;
        gold += amount;
        return MineReward(gold: amount);
      case MineEvent.friendlyMole:
        mine.addMole();
        return const MineReward(moleSeconds: Balance.moleSeconds);
    }
  }

  // The hero's upgrades in the mine.

  int mineHeroLevelOf(MineHeroUpgrade upgrade) => _mineHeroLevels[upgrade] ?? 0;

  /// They stop when the price has gone through every ore.
  static final int mineHeroMaxLevel =
      Balance.heroLevelsPerOrb * Ore.values.length;

  /// What [upgrade] gives at [level]: a multiplier for attack speed, the
  /// chance of a critical hit, or the share of health regained a second.
  static double mineHeroValueAt(MineHeroUpgrade upgrade, int level) {
    final added = Balance.mineHeroSteps[upgrade]! * level;
    return switch (upgrade) {
      MineHeroUpgrade.attackSpeed => 1 + added,
      _ => added,
    };
  }

  double mineHeroValueOf(MineHeroUpgrade upgrade) =>
      mineHeroValueAt(upgrade, mineHeroLevelOf(upgrade));

  /// The price of the next level, or null when there is none.
  Price? mineHeroCostOf(MineHeroUpgrade upgrade) {
    final level = mineHeroLevelOf(upgrade);
    if (level >= mineHeroMaxLevel) {
      return null;
    }
    final ore = Ore.values[level ~/ Balance.heroLevelsPerOrb];
    final amount =
        Balance.mineHeroCosts[upgrade]! *
        pow(Balance.mineHeroCostGrowth, level % Balance.heroLevelsPerOrb);
    return [Cost.ore(ore, amount.round())];
  }

  /// Returns whether the player could afford it.
  bool buyMineHero(MineHeroUpgrade upgrade) {
    final cost = mineHeroCostOf(upgrade);
    if (cost == null || !canPay(cost)) {
      return false;
    }
    _pay(cost);
    _mineHeroLevels[upgrade] = mineHeroLevelOf(upgrade) + 1;
    return true;
  }

  // Paying with materials, orbs or ore.

  /// How much the player has of what [cost] asks for.
  int amountOf(Cost cost) => switch (cost.resource) {
    Resource.material => materials[cost.material]!,
    Resource.orb => transmuter.orbs[cost.material]!,
    Resource.ore => mine.ores[cost.ore]!,
    Resource.bar => forge.bars[cost.ore]!,
  };

  bool canPay(Price price) =>
      price.every((cost) => amountOf(cost) >= cost.amount);

  void _pay(Price price) {
    for (final cost in price) {
      switch (cost.resource) {
        case Resource.material:
          materials[cost.material] = materials[cost.material]! - cost.amount;
        case Resource.orb:
          transmuter.orbs[cost.material] =
              transmuter.orbs[cost.material]! - cost.amount;
        case Resource.ore:
          mine.ores[cost.ore!] = mine.ores[cost.ore]! - cost.amount;
        case Resource.bar:
          forge.bars[cost.ore!] = forge.bars[cost.ore]! - cost.amount;
      }
    }
  }
}

/// What an event in the mine gave: ore, orbs, gold, or time with the kitten
/// or the mole.
class MineReward {
  const MineReward({
    this.ore,
    this.orb,
    this.amount = 0,
    this.gold = 0,
    this.kittenSeconds = 0,
    this.moleSeconds = 0,
  });

  /// The ore given, with [amount].
  final Ore? ore;

  /// The material of the orbs given, with [amount].
  final GameMaterial? orb;
  final int amount;
  final int gold;
  final double kittenSeconds;
  final double moleSeconds;
}
