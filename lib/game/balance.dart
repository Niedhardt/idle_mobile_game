import 'model/game_material.dart';
import 'model/monster.dart';
import 'model/ore.dart';
import 'model/upgrade.dart';

/// Every number that decides how hard the game is, in one place.
abstract final class Balance {
  // Character, before upgrades.
  static const double characterHealth = 20;
  static const double characterDamage = 5;

  /// Seconds between the character's attacks.
  static const double characterAttackInterval = 1;

  /// How many enemies the character hits with one attack.
  static const int characterTargets = 1;

  // Finger.

  /// The damage of one finger hit, as a share of the character's damage.
  static const double fingerDamageShare = 0.2;

  /// Seconds between finger hits while holding.
  static const double fingerInterval = 0.4;

  /// How far the finger reaches. The battlefield is 360 wide.
  static const double fingerRadius = 60;

  // Enemies.

  /// The most enemies a new player can face at once.
  static const int enemyCount = 1;

  /// Seconds between an enemy's attacks. The same for every enemy.
  static const double enemyAttackInterval = 1.5;

  /// Each monster's stats. Bats, on stages 14 to 26, start at twice the
  /// strongest slime.
  static const Map<Monster, EnemyStats> monsters = {
    Monster.greenSlime: EnemyStats(
      material: GameMaterial.greenGel,
      materials: 1,
      health: 10,
      damage: 1,
      gold: 1,
      experience: 1,
    ),
    Monster.blueSlime: EnemyStats(
      material: GameMaterial.blueGel,
      materials: 1,
      health: 25,
      damage: 3,
      gold: 3,
      experience: 3,
    ),
    Monster.redSlime: EnemyStats(
      material: GameMaterial.redGel,
      materials: 1,
      health: 60,
      damage: 8,
      gold: 8,
      experience: 8,
    ),
    Monster.purpleSlime: EnemyStats(
      material: GameMaterial.purpleGel,
      materials: 1,
      health: 150,
      damage: 20,
      gold: 20,
      experience: 20,
    ),
    Monster.greenBat: EnemyStats(
      material: GameMaterial.greenWing,
      materials: 1,
      health: 300,
      damage: 40,
      gold: 40,
      experience: 40,
    ),
    Monster.blueBat: EnemyStats(
      material: GameMaterial.blueWing,
      materials: 1,
      health: 600,
      damage: 80,
      gold: 80,
      experience: 80,
    ),
    Monster.redBat: EnemyStats(
      material: GameMaterial.redWing,
      materials: 1,
      health: 1200,
      damage: 160,
      gold: 160,
      experience: 160,
    ),
    Monster.purpleBat: EnemyStats(
      material: GameMaterial.purpleWing,
      materials: 1,
      health: 2400,
      damage: 320,
      gold: 320,
      experience: 320,
    ),
  };

  // Player level.

  /// The experience needed to go from player level 1 to 2.
  static const int firstLevelExperience = 80;

  /// Each player level needs this many times more experience than the last.
  static const double levelExperienceGrowth = 1.5;

  /// The player level that unlocks the transmutationist.
  static const int transmutationistLevel = 5;

  // Transmutationist.

  /// How much material one orb of each material takes, and how long it
  /// takes. Higher materials always need more: wings more than gel, and
  /// stronger colours more than weaker ones. Wing orbs take twice as long as
  /// gel orbs of the same colour.
  static const Map<GameMaterial, OrbStats> orbs = {
    GameMaterial.greenGel: OrbStats(materials: 20, seconds: 150),
    GameMaterial.blueGel: OrbStats(materials: 30, seconds: 300),
    GameMaterial.redGel: OrbStats(materials: 40, seconds: 600),
    GameMaterial.purpleGel: OrbStats(materials: 50, seconds: 1200),
    GameMaterial.greenWing: OrbStats(materials: 60, seconds: 300),
    GameMaterial.blueWing: OrbStats(materials: 70, seconds: 600),
    GameMaterial.redWing: OrbStats(materials: 80, seconds: 1200),
    GameMaterial.purpleWing: OrbStats(materials: 90, seconds: 2400),
  };

  /// How much each level of the upgrade for fewer materials takes off, as a
  /// share of an orb's materials. An orb always needs at least 1.
  static const double fewerMaterialsStep = 0.05;

  /// Circles the transmutationist starts with.
  static const int startingCircles = 1;

  /// How much one tap on the circle takes off the orbs, as a share of an
  /// orb's time.
  static const double transmuteTapShare = 0.005;

  /// The price of each level of the transmutationist's upgrades. The number of
  /// prices is the highest level. The first levels cost materials, later ones
  /// orbs, moving along the orbs in the order they unlock.
  static const Map<TransmuteUpgrade, List<Price>> transmuteUpgrades = {
    TransmuteUpgrade.transmutingSpeed: [
      [Cost.material(GameMaterial.greenGel, 100)],
      [Cost.material(GameMaterial.greenGel, 200)],
      [Cost.material(GameMaterial.greenGel, 400)],
      [Cost.orbs(GameMaterial.greenGel, 10)],
      [Cost.orbs(GameMaterial.greenGel, 20)],
      [Cost.orbs(GameMaterial.greenGel, 35)],
      [Cost.orbs(GameMaterial.blueGel, 10)],
      [Cost.orbs(GameMaterial.blueGel, 20)],
      [Cost.orbs(GameMaterial.blueGel, 35)],
      [Cost.orbs(GameMaterial.blueGel, 50)],
      [Cost.orbs(GameMaterial.redGel, 10)],
      [Cost.orbs(GameMaterial.redGel, 15)],
      [Cost.orbs(GameMaterial.redGel, 25)],
      [Cost.orbs(GameMaterial.redGel, 35)],
      [Cost.orbs(GameMaterial.redGel, 45)],
      [Cost.orbs(GameMaterial.purpleGel, 10)],
      [Cost.orbs(GameMaterial.purpleGel, 15)],
      [Cost.orbs(GameMaterial.purpleGel, 25)],
      [Cost.orbs(GameMaterial.purpleGel, 35)],
      [Cost.orbs(GameMaterial.purpleGel, 45)],
      [Cost.orbs(GameMaterial.greenWing, 10)],
      [Cost.orbs(GameMaterial.greenWing, 20)],
      [Cost.orbs(GameMaterial.greenWing, 30)],
      [Cost.orbs(GameMaterial.blueWing, 10)],
      [Cost.orbs(GameMaterial.blueWing, 20)],
      [Cost.orbs(GameMaterial.blueWing, 30)],
      [Cost.orbs(GameMaterial.redWing, 10)],
      [Cost.orbs(GameMaterial.redWing, 20)],
      [Cost.orbs(GameMaterial.redWing, 30)],
      [Cost.orbs(GameMaterial.purpleWing, 10)],
      [Cost.orbs(GameMaterial.purpleWing, 20)],
      [Cost.orbs(GameMaterial.purpleWing, 30)],
    ],
    // Each level unlocks the next orb, paid with orbs of the one before:
    // blue, red and purple gel, then green, blue, red and purple wing.
    TransmuteUpgrade.nextOrb: [
      [Cost.orbs(GameMaterial.greenGel, 25)],
      [Cost.orbs(GameMaterial.blueGel, 40)],
      [Cost.orbs(GameMaterial.redGel, 60)],
      [Cost.orbs(GameMaterial.purpleGel, 80)],
      [Cost.orbs(GameMaterial.greenWing, 100)],
      [Cost.orbs(GameMaterial.blueWing, 120)],
      [Cost.orbs(GameMaterial.redWing, 140)],
    ],
    TransmuteUpgrade.circles: [
      [Cost.orbs(GameMaterial.blueGel, 50)],
      [Cost.orbs(GameMaterial.redGel, 80)],
      [Cost.orbs(GameMaterial.purpleGel, 120)],
      [Cost.orbs(GameMaterial.greenWing, 60)],
      [Cost.orbs(GameMaterial.redWing, 80)],
    ],
    // One level for each orb.
    TransmuteUpgrade.fewerMaterials: [
      [Cost.orbs(GameMaterial.greenGel, 15)],
      [Cost.orbs(GameMaterial.blueGel, 15)],
      [Cost.orbs(GameMaterial.redGel, 15)],
      [Cost.orbs(GameMaterial.purpleGel, 15)],
      [Cost.orbs(GameMaterial.greenWing, 15)],
      [Cost.orbs(GameMaterial.blueWing, 15)],
      [Cost.orbs(GameMaterial.redWing, 15)],
      [Cost.orbs(GameMaterial.purpleWing, 15)],
    ],
  };

  /// How much faster each level of transmuting speed makes the circles, as a
  /// share of the starting speed.
  static const double transmutingSpeedStep = 0.05;

  // Hero upgrades, paid with orbs.

  /// What one level adds. Damage, health, gold and materials are
  /// shares: 0.1 is
  /// 10 % more. Finger damage is a share of the character's damage, and
  /// finger size is added to the finger's reach.
  static const Map<HeroUpgrade, double> heroUpgradeSteps = {
    HeroUpgrade.damage: 0.03,
    HeroUpgrade.health: 0.03,
    HeroUpgrade.gold: 0.04,
    HeroUpgrade.materials: 0.04,
    HeroUpgrade.fingerDamage: 0.02,
    HeroUpgrade.fingerSize: 3,
  };

  /// The orbs the first level costs. Each level costs [heroUpgradeCostGrowth]
  /// times more, and every [heroLevelsPerOrb] levels the price moves to the
  /// next orb, in the order they unlock, and starts over.
  static const Map<HeroUpgrade, int> heroUpgradeCosts = {
    HeroUpgrade.damage: 3,
    HeroUpgrade.health: 3,
    HeroUpgrade.gold: 4,
    HeroUpgrade.materials: 4,
    HeroUpgrade.fingerDamage: 3,
    HeroUpgrade.fingerSize: 4,
  };
  static const double heroUpgradeCostGrowth = 1.2;
  static const int heroLevelsPerOrb = 10;

  // The mine.

  /// The player level that unlocks the mine.
  static const int mineLevel = 10;

  /// Miners the player starts with.
  static const int startingMiners = 1;

  /// Each ore has this many depths.
  static const int depthsPerOre = 5;

  /// Seconds one miner takes for one haul at the first depth of each ore.
  static const Map<Ore, double> oreSeconds = {
    Ore.copper: 30,
    Ore.tin: 60,
    Ore.iron: 135,
    Ore.silver: 180,
    Ore.cobalt: 270,
    Ore.platinum: 360,
    Ore.titanium: 540,
    Ore.mithril: 720,
  };

  /// For each depth of an ore, from the top: how many times longer than
  /// [oreSeconds] a haul takes, and how much ore it gives. Deeper is slower
  /// but gives more ore per second.
  static const List<double> depthSeconds = [1, 1.5, 2, 2.5, 3];
  static const List<int> depthHauls = [1, 2, 3, 4, 5];

  /// How much faster each level of digging speed makes the miners, as a
  /// share of the starting speed.
  static const double diggingSpeedStep = 0.05;

  /// The price of each level of more miners, moving along the ores.
  static const List<Price> minerCosts = [
    [Cost.ore(Ore.copper, 60)],
    [Cost.ore(Ore.copper, 400)],
    [Cost.ore(Ore.tin, 1000)],
    [Cost.ore(Ore.iron, 1250)],
    [Cost.ore(Ore.silver, 1500)],
    [Cost.ore(Ore.cobalt, 1750)],
    [Cost.ore(Ore.platinum, 2000)],
    [Cost.ore(Ore.titanium, 2250)],
    [Cost.ore(Ore.mithril, 2500)],
    [Cost.ore(Ore.mithril, 5000)],
  ];

  /// Each level of digging speed, the next depth and rich veins costs ore. The first
  /// level costs [TieredCost.first], each level [TieredCost.growth] times
  /// more, and every [TieredCost.levelsPerOre] levels the price moves to the
  /// next ore and starts over. The next depth is paid with the ore of the
  /// deepest depth so far.
  static const Map<MiningUpgrade, TieredCost> miningCosts = {
    MiningUpgrade.diggingSpeed: TieredCost(
      first: 100,
      growth: 1.6,
      levelsPerOre: 5,
    ),
    MiningUpgrade.nextDepth: TieredCost(
      first: 150,
      growth: 1.8,
      levelsPerOre: depthsPerOre,
    ),
    // One level for each ore.
    MiningUpgrade.richVeins: TieredCost(first: 300, growth: 1, levelsPerOre: 1),
  };

  // Rich veins, which appear while the player watches the mine.

  /// Average seconds between veins before the upgrade. Each level of the
  /// upgrade makes them [veinStep] of the starting rate more often.
  static const double veinInterval = 180;
  static const double veinStep = 0.15;

  /// Seconds a vein stays before it fades.
  static const double veinSeconds = 40;

  /// Taps that break a vein.
  static const int veinTaps = 5;

  /// A vein gives this many hauls of the deepest depth.
  static const int veinHauls = 10;

  /// Places on the rock face where a vein can appear.
  static const int veinSpots = 4;

  // Events in the mine. They only give rewards.

  /// Average seconds between events, also while away.
  static const double eventInterval = 1800;

  /// Events that can wait for the player at once. More are not added.
  static const int maxWaitingEvents = 3;

  /// Gems in a gem cave, and the hauls of the deepest depth each gives.
  static const int gems = 8;
  static const int gemHauls = 3;

  /// Seconds the lost kitten digs once found, as one more miner.
  static const double kittenSeconds = 1200;

  /// Seconds the friendly mole stays, and how many times faster the miners
  /// dig then.
  static const double moleSeconds = 600;
  static const double moleSpeed = 2;

  /// A treasure cart holds gold or orbs: gold of this times the player level
  /// squared, or this many orbs of the newest orb.
  static const int treasureGoldPerLevel = 20;
  static const int treasureOrbs = 5;

  // Hero upgrades in the mine, paid with ore.

  /// What one level adds: a share of the attack speed, a chance of a
  /// critical hit, and a share of the health regained every second.
  static const Map<MineHeroUpgrade, double> mineHeroSteps = {
    MineHeroUpgrade.attackSpeed: 0.02,
    MineHeroUpgrade.criticalHits: 0.01,
    MineHeroUpgrade.regeneration: 0.001,
  };

  /// How many times the normal damage a critical hit does.
  static const double criticalDamage = 2;

  /// The ore the first level costs. It grows like the hero upgrades paid with
  /// orbs, moving to the next ore every [heroLevelsPerOrb] levels.
  static const Map<MineHeroUpgrade, int> mineHeroCosts = {
    MineHeroUpgrade.attackSpeed: 50,
    MineHeroUpgrade.criticalHits: 60,
    MineHeroUpgrade.regeneration: 40,
  };
  static const double mineHeroCostGrowth = 1.25;

  // The blacksmith, inside the mine.

  /// How much ore one bar of each ore takes, with one orb of the same place
  /// in the order, and how long it takes.
  static const Map<Ore, BarStats> bars = {
    Ore.copper: BarStats(ore: 20, seconds: 120),
    Ore.tin: BarStats(ore: 25, seconds: 180),
    Ore.iron: BarStats(ore: 30, seconds: 240),
    Ore.silver: BarStats(ore: 35, seconds: 300),
    Ore.cobalt: BarStats(ore: 40, seconds: 420),
    Ore.platinum: BarStats(ore: 45, seconds: 540),
    Ore.titanium: BarStats(ore: 50, seconds: 720),
    Ore.mithril: BarStats(ore: 60, seconds: 900),
  };

  /// Forges the blacksmith starts with.
  static const int startingForges = 1;

  /// How much one tap on the forge takes off the bars, as a share of a bar's
  /// time.
  static const double smeltTapShare = 0.005;

  /// What one level of each smithing upgrade adds, as a share: faster
  /// smelting, faster digging, more damage and more health. Forges and
  /// lanterns count one each.
  static const Map<SmithingUpgrade, double> smithingSteps = {
    SmithingUpgrade.smeltingSpeed: 0.05,
    SmithingUpgrade.forges: 1,
    SmithingUpgrade.pickaxe: 0.04,
    SmithingUpgrade.lantern: 1,
    SmithingUpgrade.weapon: 0.05,
    SmithingUpgrade.armour: 0.05,
  };

  /// The price of each level of more forges, in bars.
  static const List<Price> forgeCosts = [
    [Cost.bars(Ore.copper, 10)],
    [Cost.bars(Ore.iron, 10)],
    [Cost.bars(Ore.cobalt, 10)],
    [Cost.bars(Ore.titanium, 10)],
  ];

  /// The other smithing upgrades cost bars, moving to the next bar every
  /// [TieredCost.levelsPerOre] levels. Lantern N, made of bar N, lights the
  /// way to the first depth of ore N + 1, so there is one fewer lantern than
  /// ores.
  static const Map<SmithingUpgrade, TieredCost> smithingCosts = {
    SmithingUpgrade.smeltingSpeed: TieredCost(
      first: 3,
      growth: 1.5,
      levelsPerOre: 5,
    ),
    SmithingUpgrade.pickaxe: TieredCost(first: 4, growth: 1.4, levelsPerOre: 5),
    SmithingUpgrade.lantern: TieredCost(first: 8, growth: 1, levelsPerOre: 1),
    SmithingUpgrade.weapon: TieredCost(first: 4, growth: 1.4, levelsPerOre: 5),
    SmithingUpgrade.armour: TieredCost(first: 4, growth: 1.4, levelsPerOre: 5),
  };

  // Gold.

  /// The chance that an enemy drops gold.
  static const double goldChance = 0.15;

  /// A new player's first enemies always drop gold, to pay for a first upgrade.
  static const int guaranteedGoldKills = 5;

  /// [UpgradeStats.step] is what one level adds. For attack speed it is a share
  /// of the starting speed.
  static const Map<Upgrade, UpgradeStats> upgrades = {
    Upgrade.damage: UpgradeStats(step: 2, cost: 5, costGrowth: 1.3),
    Upgrade.attackSpeed: UpgradeStats(
      step: 0.1,
      cost: 8,
      costGrowth: 1.45,
      maxLevel: 20,
    ),
    Upgrade.health: UpgradeStats(step: 10, cost: 5, costGrowth: 1.3),
    Upgrade.targets: UpgradeStats(
      step: 1,
      cost: 25,
      costGrowth: 2.2,
      maxLevel: 7,
    ),
    Upgrade.maxEnemies: UpgradeStats(
      step: 1,
      cost: 20,
      costGrowth: 2.2,
      maxLevel: 7,
    ),
  };

  // Offline.

  /// How fast the game goes while closed, as a share of playing.
  static const double offlineSpeed = 0.5;

  /// The longest time away that counts.
  static const Duration offlineMaxAway = Duration(hours: 24);

  /// Shorter times away count as nothing.
  static const Duration offlineMinAway = Duration(minutes: 1);

  /// At most this many seconds of the offline battle are played in full.
  /// The rest uses the earnings per second of the last [offlineRateWindow].
  static const double offlinePlayedSeconds = 3600;
  static const double offlineRateWindow = 1800;

  // Pacing, in seconds.

  /// From a wave appearing to the character's first strike.
  static const double firstStrikeDelay = 0.4;

  /// From a wave being cleared to the next one appearing.
  static const double waveDelay = 0.6;

  /// From a defeat to the new run starting.
  static const double defeatDelay = 2;
}

class EnemyStats {
  const EnemyStats({
    required this.health,
    required this.damage,
    required this.gold,
    required this.material,
    required this.materials,
    required this.experience,
  });

  final double health;
  final double damage;

  /// How much gold it drops, when it drops any.
  final int gold;

  /// The material it drops.
  final GameMaterial material;

  /// How much of [material] it always drops.
  final int materials;

  /// How much experience it always gives.
  final int experience;
}

class OrbStats {
  const OrbStats({required this.materials, required this.seconds});

  /// How much of its material one orb takes, before the upgrade for fewer
  /// materials.
  final int materials;
  final double seconds;
}

class BarStats {
  const BarStats({required this.ore, required this.seconds});

  /// How much of its ore one bar takes. It also takes one orb.
  final int ore;
  final double seconds;
}

class TieredCost {
  const TieredCost({
    required this.first,
    required this.growth,
    required this.levelsPerOre,
  });

  final int first;
  final double growth;
  final int levelsPerOre;
}

class UpgradeStats {
  const UpgradeStats({
    required this.step,
    required this.cost,
    required this.costGrowth,
    this.maxLevel,
  });

  final double step;

  /// The price of the first level. Each level costs [costGrowth] times more.
  final int cost;
  final double costGrowth;

  /// Null when the upgrade has no limit.
  final int? maxLevel;
}
