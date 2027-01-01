import 'package:flutter_test/flutter_test.dart';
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

  test('the character strikes first, even when it attacks very slowly', () {
    final log = <String>[];
    final battle = Battle(attackInterval: 60, enemyCount: 3)
      ..onEnemyHit = ((_, _) => log.add('character'))
      ..onCharacterHit = ((_, _) => log.add('enemy'));
    runUntil(battle, () => log.length == 4);
    expect(log, ['character', 'enemy', 'enemy', 'enemy']);
  });

  test('killing the whole wave in the first strike means taking no damage', () {
    final battle = Battle(damage: 10000, targets: 4, enemyCount: 4);
    runUntil(battle, () => battle.level == Level.last);
    expect(battle.health, battle.maxHealth);
  });

  test('one strike hits as many enemies as the character has targets', () {
    final battle = Battle(targets: 2, enemyCount: 3);
    runUntil(battle, () => battle.enemies.any((e) => e.health < e.maxHealth));
    expect(battle.enemies.map((e) => e.health < e.maxHealth), [
      true,
      true,
      false,
    ]);
  });

  test('a level is only cleared when every enemy is dead', () {
    final battle = Battle(damage: 1000, enemyCount: 2);
    runUntil(battle, () => battle.enemies.where((e) => !e.isAlive).length == 1);
    expect(battle.level, 1);
    runUntil(battle, () => battle.enemies.every((e) => !e.isAlive));
    expect(battle.level, 2);
  });

  test('a defeat restarts at level 1 with full health', () {
    final battle = Battle();
    runUntil(battle, () => battle.phase == BattlePhase.defeated);
    expect(battle.level, greaterThan(1));
    expect(battle.health, 0);
    runUntil(battle, () => battle.phase == BattlePhase.fighting);
    expect(battle.level, 1);
    expect(battle.health, battle.maxHealth);
  });

  test('the last level repeats', () {
    var waves = 0;
    final battle = Battle(damage: 10000)..onEnemiesChanged = () => waves++;
    runUntil(battle, () => waves == Level.last + 3);
    expect(battle.level, Level.last);
  });

  test('one long update gives the same result as many short ones', () {
    final short = Battle();
    for (var i = 0; i < 200; i++) {
      short.update(0.05);
    }
    final long = Battle()..update(10);
    expect(long.level, short.level);
    expect(long.health, short.health);
  });
}
