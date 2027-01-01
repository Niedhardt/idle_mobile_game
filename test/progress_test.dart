import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/monster.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';

void main() {
  group('drops', () {
    test('every kill drops gel, and the first kills always drop gold', () {
      final progress = Progress();
      final never = _FixedRandom(0.99);
      for (var i = 0; i < Balance.guaranteedGoldKills; i++) {
        expect(progress.collectDrops(Monster.greenSlime, never), 1);
      }
      expect(progress.collectDrops(Monster.greenSlime, never), 0);
      expect(
        progress.materials[GameMaterial.greenGel],
        Balance.guaranteedGoldKills + 1,
      );
      expect(progress.kills, Balance.guaranteedGoldKills + 1);
    });

    test('slimes drop only gel of their own colour', () {
      final progress = Progress()
        ..collectDrops(Monster.purpleSlime, _FixedRandom(0.99));
      expect(
        progress.materials[GameMaterial.purpleGel],
        Balance.monsters[Monster.purpleSlime]!.materials,
      );
      for (final other in [
        GameMaterial.greenGel,
        GameMaterial.blueGel,
        GameMaterial.redGel,
      ]) {
        expect(progress.materials[other], 0);
      }
    });

    test('after that, gold drops at the gold chance', () {
      final progress = Progress()..kills = Balance.guaranteedGoldKills;
      final random = Random(1);
      var drops = 0;
      for (var i = 0; i < 10000; i++) {
        if (progress.collectDrops(Monster.blueSlime, random) > 0) {
          drops++;
        }
      }
      expect(drops / 10000, closeTo(Balance.goldChance, 0.02));
    });

    test('stronger slimes drop more gold and experience', () {
      final stats = [
        for (final c in SlimeColor.values)
          Balance.monsters[Monster.of(MonsterKind.slime, c)]!,
      ];
      for (var i = 1; i < stats.length; i++) {
        expect(stats[i].gold, greaterThan(stats[i - 1].gold));
        expect(stats[i].experience, greaterThan(stats[i - 1].experience));
      }
    });
  });

  group('upgrades', () {
    test('buying costs gold, raises the level and the price', () {
      final progress = Progress()..gold = 100;
      final price = progress.costOf(Upgrade.damage)!;
      final before = progress.valueOf(Upgrade.damage);
      expect(progress.buy(Upgrade.damage), isTrue);
      expect(progress.gold, 100 - price);
      expect(progress.valueOf(Upgrade.damage), greaterThan(before));
      expect(progress.costOf(Upgrade.damage), greaterThan(price));
    });

    test('cannot buy without enough gold', () {
      final progress = Progress();
      expect(progress.buy(Upgrade.health), isFalse);
      expect(progress.levelOf(Upgrade.health), 0);
    });

    test('upgrades with a limit stop at it', () {
      final progress = Progress()..gold = 1 << 40;
      while (progress.buy(Upgrade.targets)) {}
      expect(
        progress.levelOf(Upgrade.targets),
        Balance.upgrades[Upgrade.targets]!.maxLevel,
      );
      expect(progress.costOf(Upgrade.targets), isNull);
    });

    test('every upgrade makes the character stronger', () {
      for (final upgrade in Upgrade.values) {
        expect(
          Progress.valueAt(upgrade, 1),
          greaterThan(Progress.valueAt(upgrade, 0)),
          reason: upgrade.name,
        );
      }
    });
  });

  group('number of enemies', () {
    test('a new player faces 1 enemy', () {
      final progress = Progress();
      expect([progress.enemyCount, progress.maxEnemies], [1, 1]);
    });

    test('stays between 1 and the maximum', () {
      final progress = Progress()..enemyCount = 5;
      expect(progress.enemyCount, 1);
      progress.enemyCount = 0;
      expect(progress.enemyCount, 1);
    });

    test('the suggestion is what the character can hit, up to the maximum', () {
      final progress = Progress()..gold = 1 << 20;
      progress
        ..buy(Upgrade.targets)
        ..buy(Upgrade.targets);
      expect(progress.suggestedEnemyCount, 1);
      progress.buy(Upgrade.maxEnemies);
      expect(progress.suggestedEnemyCount, 2);
    });
  });

  test('a saved game reads back the same', () {
    final progress = Progress()
      ..gold = 1 << 20
      ..experience = 300;
    progress.materials[GameMaterial.redGel] = 7;
    progress
      ..buy(Upgrade.damage)
      ..buy(Upgrade.maxEnemies)
      ..buy(Upgrade.maxEnemies)
      ..enemyCount = 3;
    final copy = Progress.fromJson(progress.toJson());
    expect(copy.toJson(), progress.toJson());
  });

  test('a damaged save is corrected instead of crashing', () {
    final progress = Progress.fromJson({
      'gold': -5,
      'gel': 'lots',
      'upgrades': {'damage': 3, 'targets': 999},
      'enemyCount': 50,
    });
    expect(progress.gold, 0);
    expect(progress.materials.values, everyElement(0));
    expect(progress.levelOf(Upgrade.damage), 3);
    expect(
      progress.levelOf(Upgrade.targets),
      Balance.upgrades[Upgrade.targets]!.maxLevel,
    );
    expect(progress.enemyCount, progress.maxEnemies);
  });

  test('a save from before the four gels keeps its gel as green gel', () {
    final progress = Progress.fromJson({'gold': 3, 'gel': 12});
    expect(progress.materials[GameMaterial.greenGel], 12);
    expect(progress.materials[GameMaterial.blueGel], 0);
    expect(progress.gold, 3);
  });

  test('a save from before materials keeps its gel', () {
    final progress = Progress.fromJson({
      'gels': {'green': 5, 'red': 2},
      'hero': {'gel': 3},
    });
    expect(progress.materials[GameMaterial.greenGel], 5);
    expect(progress.materials[GameMaterial.redGel], 2);
    expect(progress.materials[GameMaterial.blueGel], 0);
    expect(progress.heroLevelOf(HeroUpgrade.materials), 3);
  });

  test('kills give gel of their own colour and experience', () {
    final progress = Progress()..collectDrops(Monster.redSlime, Random(1));
    expect(
      progress.materials[GameMaterial.redGel],
      Balance.monsters[Monster.redSlime]!.materials,
    );
    expect(progress.materials[GameMaterial.greenGel], 0);
    expect(progress.materials[GameMaterial.purpleGel], 0);
    expect(progress.experience, Balance.monsters[Monster.redSlime]!.experience);
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final double value;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}
