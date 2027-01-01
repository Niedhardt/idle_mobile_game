import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/level.dart';

void main() {
  /// Runs the battle in small steps until [done], failing after [limit] seconds.
  void runUntil(Battle battle, bool Function() done, {double limit = 300}) {
    for (var time = 0.0; !done(); time += 0.02) {
      if (time > limit) {
        fail('Did not happen within $limit seconds');
      }
      battle.update(0.02);
    }
  }

  Battle strongBattle() => Battle(damage: 1000, maxHealth: 1e9);

  group('finger', () {
    test('damages every touched enemy, without waiting for the character', () {
      final battle = Battle(attackInterval: 1000, enemyCount: 3);
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      battle.touchedEnemies = () => battle.enemies.take(2);
      battle.update(0.01);
      expect(battle.enemies.map((e) => e.maxHealth - e.health), [
        battle.fingerDamage,
        battle.fingerDamage,
        0,
      ]);
    });

    test('hits once per interval, however often the player taps', () {
      final battle = Battle(attackInterval: 1000);
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      var hits = 0;
      battle.onEnemyHit = (_, _) => hits++;
      for (var i = 0; i < 10; i++) {
        battle.touchedEnemies = () => battle.enemies;
        battle.update(0.01);
        battle.touchedEnemies = () => const [];
        battle.update(0.01);
      }
      expect(hits, 1);
      expect(Balance.fingerInterval, greaterThan(0.2));
    });

    test('can kill the last enemy and clear the level', () {
      final battle = Battle(attackInterval: 1000, damage: 100);
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      battle.touchedEnemies = () => battle.enemies;
      runUntil(battle, () => battle.level == 2);
    });
  });

  group('level controls', () {
    test('up only goes as far as the highest level reached', () {
      final battle = strongBattle();
      runUntil(battle, () => battle.level == 4);
      expect(battle.canGoUp, isFalse);
      battle
        ..goDown()
        ..goDown();
      expect(battle.level, 2);
      expect(battle.canGoUp, isTrue);
      battle.auto = false;
      battle
        ..goUp()
        ..goUp()
        ..goUp();
      expect(battle.level, 4);
    });

    test('changing stage with the arrows turns Auto off', () {
      final battle = strongBattle();
      runUntil(battle, () => battle.level == 3);
      expect(battle.auto, isTrue);
      battle.goDown();
      expect(battle.auto, isFalse);

      // The hero stays on the chosen stage.
      final waves = <int>[];
      battle.onEnemiesChanged = () => waves.add(battle.level);
      runUntil(battle, () => waves.length >= 3);
      expect(waves.toSet(), {2});

      battle
        ..auto = true
        ..goUp();
      expect(battle.auto, isFalse);
    });

    test('an arrow that cannot move leaves Auto alone', () {
      final battle = strongBattle()..goDown();
      expect(battle.level, 1);
      expect(battle.auto, isTrue);
    });

    test('down stops at level 1', () {
      final battle = strongBattle()..goDown();
      expect(battle.level, 1);
      expect(battle.canGoDown, isFalse);
    });

    test('changing level replaces the enemies on the screen', () {
      final battle = strongBattle()..enemyCount = 4;
      runUntil(battle, () => battle.level == 3);
      battle.auto = false;
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      battle.goDown();
      expect(battle.enemies, isEmpty);
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      expect(battle.level, 2);
      expect(battle.enemies.map((e) => e.monster.color.name), [
        'green',
        'green',
        'green',
        'blue',
      ]);
    });

    test(
      'with Auto off, the same level repeats but still unlocks the next',
      () {
        final battle = strongBattle()..auto = false;
        var waves = 0;
        battle.onEnemiesChanged = () => waves++;
        runUntil(battle, () => waves == 5);
        expect(battle.level, 1);
        expect(battle.highestLevel, 2);
      },
    );

    test('a defeat turns Auto on and resets the highest level', () {
      final battle = Battle();
      runUntil(battle, () => battle.level == 3);
      battle.auto = false;
      runUntil(battle, () => battle.phase == BattlePhase.defeated);
      expect(battle.canGoUp, isFalse);
      expect(battle.canGoDown, isFalse);
      runUntil(battle, () => battle.phase == BattlePhase.fighting);
      expect(battle.auto, isTrue);
      expect(battle.highestLevel, 1);
    });

    test('the highest level never goes past the last level', () {
      final battle = strongBattle();
      var waves = 0;
      battle.onEnemiesChanged = () => waves++;
      runUntil(battle, () => waves == Level.last + 5);
      expect(battle.highestLevel, Level.last);
    });
  });

  group('restoring a run', () {
    test('continues where the player was', () {
      final battle = Battle()
        ..restoreRun(level: 3, highestLevel: 5, health: 12, auto: false);
      expect(
        [battle.level, battle.highestLevel, battle.health, battle.auto],
        [3, 5, 12, false],
      );
    });

    test('corrects values that are out of range', () {
      final battle = Battle()
        ..restoreRun(level: 99, highestLevel: 99, health: 1e6, auto: true);
      expect(battle.highestLevel, Level.last);
      expect(battle.level, Level.last);
      expect(battle.health, battle.maxHealth);
    });

    test('starts over when the saved run had ended', () {
      final battle = Battle()
        ..restoreRun(level: 7, highestLevel: 7, health: 0, auto: false);
      expect([battle.level, battle.auto], [1, true]);
    });
  });
}
