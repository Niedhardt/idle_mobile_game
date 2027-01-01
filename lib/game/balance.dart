import 'model/game_material.dart';
import 'model/monster.dart';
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
    GameMaterial.greenGel: OrbStats(materials: 20, seconds: 300),
    GameMaterial.blueGel: OrbStats(materials: 30, seconds: 600),
    GameMaterial.redGel: OrbStats(materials: 40, seconds: 1200),
    GameMaterial.purpleGel: OrbStats(materials: 50, seconds: 2400),
    GameMaterial.greenWing: OrbStats(materials: 60, seconds: 600),
    GameMaterial.blueWing: OrbStats(materials: 70, seconds: 1200),
    GameMaterial.redWing: OrbStats(materials: 80, seconds: 2400),
    GameMaterial.purpleWing: OrbStats(materials: 90, seconds: 4800),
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
  /// orbs. From blue on, prices also take a few wing orbs one colour weaker.
  static const Map<TransmuteUpgrade, List<Price>> transmuteUpgrades = {
    TransmuteUpgrade.transmutingSpeed: [
      [Cost.material(GameMaterial.greenGel, 100)],
      [Cost.material(GameMaterial.greenGel, 200)],
      [Cost.material(GameMaterial.greenGel, 400)],
      [Cost.orbs(GameMaterial.greenGel, 10)],
      [Cost.orbs(GameMaterial.greenGel, 20)],
      [Cost.orbs(GameMaterial.greenGel, 35)],
      [
        Cost.orbs(GameMaterial.blueGel, 10),
        Cost.orbs(GameMaterial.greenWing, 2),
      ],
      [
        Cost.orbs(GameMaterial.blueGel, 20),
        Cost.orbs(GameMaterial.greenWing, 4),
      ],
      [
        Cost.orbs(GameMaterial.blueGel, 35),
        Cost.orbs(GameMaterial.greenWing, 7),
      ],
      [
        Cost.orbs(GameMaterial.blueGel, 50),
        Cost.orbs(GameMaterial.greenWing, 10),
      ],
      [Cost.orbs(GameMaterial.redGel, 10), Cost.orbs(GameMaterial.blueWing, 2)],
      [Cost.orbs(GameMaterial.redGel, 15), Cost.orbs(GameMaterial.blueWing, 3)],
      [Cost.orbs(GameMaterial.redGel, 25), Cost.orbs(GameMaterial.blueWing, 5)],
      [Cost.orbs(GameMaterial.redGel, 35), Cost.orbs(GameMaterial.blueWing, 7)],
      [Cost.orbs(GameMaterial.redGel, 45), Cost.orbs(GameMaterial.blueWing, 9)],
      [
        Cost.orbs(GameMaterial.purpleGel, 10),
        Cost.orbs(GameMaterial.redWing, 2),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 15),
        Cost.orbs(GameMaterial.redWing, 3),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 25),
        Cost.orbs(GameMaterial.redWing, 5),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 35),
        Cost.orbs(GameMaterial.redWing, 7),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 45),
        Cost.orbs(GameMaterial.redWing, 9),
      ],
    ],
    // Each level unlocks the next colour of orb: blue, red, then purple.
    TransmuteUpgrade.nextColour: [
      [Cost.orbs(GameMaterial.greenGel, 25)],
      [
        Cost.orbs(GameMaterial.blueGel, 40),
        Cost.orbs(GameMaterial.greenWing, 8),
      ],
      [
        Cost.orbs(GameMaterial.redGel, 60),
        Cost.orbs(GameMaterial.blueWing, 12),
      ],
    ],
    TransmuteUpgrade.circles: [
      [
        Cost.orbs(GameMaterial.blueGel, 50),
        Cost.orbs(GameMaterial.greenWing, 10),
      ],
      [
        Cost.orbs(GameMaterial.redGel, 80),
        Cost.orbs(GameMaterial.blueWing, 16),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 120),
        Cost.orbs(GameMaterial.redWing, 24),
      ],
    ],
    TransmuteUpgrade.fewerMaterials: [
      [Cost.orbs(GameMaterial.greenGel, 15)],
      [Cost.orbs(GameMaterial.greenGel, 30)],
      [
        Cost.orbs(GameMaterial.blueGel, 15),
        Cost.orbs(GameMaterial.greenWing, 3),
      ],
      [
        Cost.orbs(GameMaterial.blueGel, 30),
        Cost.orbs(GameMaterial.greenWing, 6),
      ],
      [Cost.orbs(GameMaterial.redGel, 15), Cost.orbs(GameMaterial.blueWing, 3)],
      [Cost.orbs(GameMaterial.redGel, 30), Cost.orbs(GameMaterial.blueWing, 6)],
      [
        Cost.orbs(GameMaterial.purpleGel, 15),
        Cost.orbs(GameMaterial.redWing, 3),
      ],
      [
        Cost.orbs(GameMaterial.purpleGel, 30),
        Cost.orbs(GameMaterial.redWing, 6),
      ],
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

  /// The gel orbs the first level costs. Each level costs
  /// [heroUpgradeCostGrowth] times more, and every [heroLevelsPerColour]
  /// levels the price moves to the next colour and starts over. From blue on,
  /// it also takes [heroWingShare] as many wing orbs one colour weaker.
  static const Map<HeroUpgrade, int> heroUpgradeCosts = {
    HeroUpgrade.damage: 3,
    HeroUpgrade.health: 3,
    HeroUpgrade.gold: 4,
    HeroUpgrade.materials: 4,
    HeroUpgrade.fingerDamage: 3,
    HeroUpgrade.fingerSize: 4,
  };
  static const double heroUpgradeCostGrowth = 1.2;
  static const int heroLevelsPerColour = 10;
  static const double heroWingShare = 0.2;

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
