import 'dart:math';

import '../balance.dart';
import 'level.dart';
import 'monster.dart';

enum BattlePhase { betweenWaves, fighting, defeated }

class Enemy {
  Enemy(this.monster) : health = Balance.monsters[monster]!.health;

  final Monster monster;
  double health;
  double _attackTimer = Balance.enemyAttackInterval;

  double get maxHealth => Balance.monsters[monster]!.health;
  double get damage => Balance.monsters[monster]!.damage;
  bool get isAlive => health > 0;
}

/// The rules of the fight. Knows nothing about how it is drawn.
class Battle {
  Battle({
    this.maxHealth = Balance.characterHealth,
    this.damage = Balance.characterDamage,
    this.attackInterval = Balance.characterAttackInterval,
    this.targets = Balance.characterTargets,
    this.enemyCount = Balance.enemyCount,
    Random? random,
  }) : health = maxHealth,
       _random = random ?? Random();

  /// Long updates are split up so that attacks still happen in order.
  static const double _maxStep = 0.05;

  double maxHealth;
  double damage;
  double attackInterval;
  int targets;
  int enemyCount;

  /// The chance that one of the character's attacks is a critical hit, which
  /// does [Balance.criticalDamage] times the damage.
  double critChance = 0;

  /// The share of the maximum health regained every second, except while
  /// defeated.
  double regeneration = 0;

  final Random _random;

  double health;
  int level = 1;

  /// The highest level the player can go to in this run.
  int highestLevel = 1;

  /// Whether clearing a level moves on to the next one.
  bool auto = true;

  /// The enemies under the player's finger.
  Iterable<Enemy> Function() touchedEnemies = () => const [];

  List<Enemy> enemies = [];
  BattlePhase phase = BattlePhase.betweenWaves;

  /// A new wave appeared, or the current one was left behind.
  void Function()? onEnemiesChanged;
  void Function()? onCharacterAttack;
  void Function(Enemy enemy, double damage)? onEnemyHit;
  void Function(Enemy enemy)? onEnemyKilled;
  void Function(Enemy enemy, double damage)? onCharacterHit;
  void Function()? onDefeat;

  /// A stage was cleared: every enemy in its wave was defeated.
  void Function(int level)? onLevelCleared;

  double _phaseTimer = Balance.waveDelay;
  double _strikeTimer = 0;
  double _fingerTimer = 0;
  bool _hasStruck = false;

  /// The finger's damage, as a share of the character's.
  double fingerShare = Balance.fingerDamageShare;

  double get fingerDamage => max(1, (damage * fingerShare).roundToDouble());

  bool get canGoUp => phase != BattlePhase.defeated && level < highestLevel;
  bool get canGoDown => phase != BattlePhase.defeated && level > 1;

  /// The player chose a stage, so Auto turns off and the hero stays there.
  void goUp() {
    if (canGoUp) {
      auto = false;
      _leaveFor(level + 1);
    }
  }

  /// The player chose a stage, so Auto turns off and the hero stays there.
  void goDown() {
    if (canGoDown) {
      auto = false;
      _leaveFor(level - 1);
    }
  }

  /// Continues a saved run. A run that had ended starts over instead.
  void restoreRun({
    required int level,
    required int highestLevel,
    required double health,
    required bool auto,
  }) {
    if (health <= 0) {
      return;
    }
    this.highestLevel = highestLevel.clamp(1, Level.last);
    this.level = level.clamp(1, this.highestLevel);
    this.health = min(health, maxHealth);
    this.auto = auto;
  }

  /// Starts a new run on [level] with full health, such as after time away.
  /// With [auto] off, the arrows can go up to [highestLevel].
  void startRunAt(int level, {bool auto = true, int? highestLevel}) {
    this.level = level.clamp(1, Level.last);
    this.highestLevel = max(
      this.level,
      highestLevel ?? this.level,
    ).clamp(1, Level.last);
    health = maxHealth;
    this.auto = auto;
    _leaveFor(this.level);
  }

  void update(double dt) {
    while (dt > 0) {
      final step = min(dt, _maxStep);
      _step(step);
      dt -= step;
    }
  }

  void _step(double dt) {
    _fingerTimer = max(0, _fingerTimer - dt);
    if (phase != BattlePhase.defeated) {
      health = min(maxHealth, health + regeneration * maxHealth * dt);
    }
    if (phase == BattlePhase.fighting) {
      _fight(dt);
      return;
    }
    _phaseTimer -= dt;
    if (_phaseTimer > 0) {
      return;
    }
    if (phase == BattlePhase.defeated) {
      level = 1;
      highestLevel = 1;
      auto = true;
      health = maxHealth;
    }
    _spawnWave();
  }

  void _leaveFor(int newLevel) {
    level = newLevel;
    enemies = [];
    phase = BattlePhase.betweenWaves;
    _phaseTimer = Balance.waveDelay;
    onEnemiesChanged?.call();
  }

  void _spawnWave() {
    enemies = Level(level).enemies(enemyCount).map(Enemy.new).toList();
    phase = BattlePhase.fighting;
    _strikeTimer = Balance.firstStrikeDelay;
    _hasStruck = false;
    onEnemiesChanged?.call();
  }

  void _fight(double dt) {
    // Enemies wait for the character's first strike on the wave.
    final enemiesCanAttack = _hasStruck;

    _touch();
    _strikeTimer -= dt;
    if (_strikeTimer <= 0 && _anyAlive) {
      _strikeTimer += attackInterval;
      _hasStruck = true;
      _strike();
    }
    if (!_anyAlive) {
      _clearLevel();
      return;
    }

    if (!enemiesCanAttack) {
      return;
    }
    for (final enemy in enemies.where((enemy) => enemy.isAlive)) {
      enemy._attackTimer -= dt;
      if (enemy._attackTimer > 0) {
        continue;
      }
      enemy._attackTimer += Balance.enemyAttackInterval;
      health = max(0, health - enemy.damage);
      onCharacterHit?.call(enemy, enemy.damage);
      if (health == 0) {
        phase = BattlePhase.defeated;
        _phaseTimer = Balance.defeatDelay;
        onDefeat?.call();
        return;
      }
    }
  }

  bool get _anyAlive => enemies.any((enemy) => enemy.isAlive);

  void _clearLevel() {
    onLevelCleared?.call(level);
    final next = min(level + 1, Level.last);
    highestLevel = max(highestLevel, next);
    if (auto) {
      level = next;
    }
    phase = BattlePhase.betweenWaves;
    _phaseTimer = Balance.waveDelay;
  }

  /// The finger timer keeps running between holds, so tapping fast does not
  /// deal more damage than holding.
  void _touch() {
    if (_fingerTimer > 0) {
      return;
    }
    final touched = touchedEnemies().where((enemy) => enemy.isAlive).toList();
    if (touched.isEmpty) {
      return;
    }
    _fingerTimer = Balance.fingerInterval;
    for (final enemy in touched) {
      _hit(enemy, fingerDamage);
    }
  }

  void _strike() {
    onCharacterAttack?.call();
    final critical = critChance > 0 && _random.nextDouble() < critChance;
    final struck = enemies.where((enemy) => enemy.isAlive).take(targets);
    for (final enemy in struck.toList()) {
      _hit(enemy, critical ? damage * Balance.criticalDamage : damage);
    }
  }

  void _hit(Enemy enemy, double damage) {
    enemy.health = max(0, enemy.health - damage);
    onEnemyHit?.call(enemy, damage);
    if (!enemy.isAlive) {
      onEnemyKilled?.call(enemy);
    }
  }
}
