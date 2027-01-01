import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/mine.dart';
import 'package:idle_mobile_game/game/model/offline.dart';
import 'package:idle_mobile_game/game/model/ore.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';

void main() {
  /// A player with plenty of every ore.
  Progress rich() {
    final progress = Progress();
    for (final ore in Ore.values) {
      progress.mine.ores[ore] = 1000000;
    }
    return progress;
  }

  group('the mine', () {
    test('there is one ore for each material, so each pairs with an orb', () {
      expect(Ore.values.length, GameMaterial.values.length);
      expect(Mine.depthCount, Ore.values.length * Balance.depthsPerOre);
      expect(Mine.oreAt(0), Ore.copper);
      expect(Mine.oreAt(Balance.depthsPerOre), Ore.tin);
      expect(Mine.oreAt(Mine.depthCount - 1), Ore.mithril);
    });

    test('deeper depths give more ore in a haul, and more per second', () {
      for (var depth = 1; depth < Mine.depthCount; depth++) {
        if (Mine.oreAt(depth) == Mine.oreAt(depth - 1)) {
          expect(Mine.haulAt(depth), greaterThan(Mine.haulAt(depth - 1)));
          expect(Mine.secondsAt(depth), greaterThan(Mine.secondsAt(depth - 1)));
          expect(
            Mine.orePerSecondAt(depth),
            greaterThan(Mine.orePerSecondAt(depth - 1)),
          );
        }
      }
      // Deeper ores take longer to dig.
      for (var i = 1; i < Ore.values.length; i++) {
        expect(
          Balance.oreSeconds[Ore.values[i]],
          greaterThan(Balance.oreSeconds[Ore.values[i - 1]]!),
        );
      }
    });

    test('the first miner digs copper at the first depth', () {
      final mine = Mine();
      expect(mine.minerCount, 1);
      expect(mine.minersAt(0), 1);
      mine.update(Mine.secondsAt(0) - 0.01);
      expect(mine.ores[Ore.copper], 0);
      mine.update(0.02);
      expect(mine.ores[Ore.copper], Mine.haulAt(0));
    });

    test('a long update brings up every haul, with more miners and speed', () {
      final mine = Mine(miners: 3, unlockedDepths: 2)..speed = 2;
      expect(mine.minersAt(1), 3);
      final hauls = <int>[];
      mine.onHaul = (ore, amount) => hauls.add(amount);
      mine.update(Mine.secondsAt(1) * 10);
      // 3 miners at twice the speed: 60 hauls.
      expect(mine.ores[Ore.copper], 60 * Mine.haulAt(1));
      expect(hauls.fold(0, (sum, n) => sum + n), 60 * Mine.haulAt(1));
    });

    test('miners can be moved between the depths that are open', () {
      final mine = Mine(miners: 2, unlockedDepths: 3);
      expect(mine.minersAt(2), 2);
      expect(mine.idleMiners, 0);
      expect(mine.canAdd(0), isFalse);

      mine.remove(2);
      expect(mine.idleMiners, 1);
      expect(mine.canAdd(0), isTrue);
      expect(mine.canAdd(3), isFalse);
      mine
        ..add(0)
        ..add(0);
      expect(mine.minersAt(0), 1);
      expect(mine.idleMiners, 0);

      mine.moveAllTo(1);
      expect([mine.minersAt(0), mine.minersAt(1), mine.minersAt(2)], [0, 2, 0]);
      mine.moveAllTo(5);
      expect(mine.minersAt(1), 2);
    });

    test('idle miners dig nothing', () {
      final mine = Mine()..remove(0);
      mine.update(10000);
      expect(mine.ores[Ore.copper], 0);
      expect(mine.secondsLeftAt(0), isNull);
    });

    test('a depth keeps its progress when its miner moves away', () {
      final mine = Mine(unlockedDepths: 2)..moveAllTo(0);
      mine.update(Mine.secondsAt(0) / 2);
      expect(mine.progressAt(0), closeTo(0.5, 1e-9));
      mine.moveAllTo(1);
      mine.moveAllTo(0);
      mine.update(Mine.secondsAt(0) / 2 + 0.001);
      expect(mine.ores[Ore.copper], Mine.haulAt(0));
    });

    test('the mine is saved, and a damaged save is corrected', () {
      final mine = Mine(miners: 3, unlockedDepths: 4)
        ..remove(3)
        ..add(1)
        ..ores[Ore.tin] = 12;
      mine.update(Mine.secondsAt(1) / 4);
      final copy = Mine.fromJson(mine.toJson(), miners: 3, unlockedDepths: 4);
      expect(copy.toJson(), mine.toJson());

      final damaged = Mine.fromJson(
        {
          'ores': {'copper': -5, 'tin': 'lots'},
          'miners': [9, 9, 'x'],
          'progress': [7, -1],
        },
        miners: 2,
        unlockedDepths: 2,
      );
      expect(damaged.ores[Ore.copper], 0);
      expect(damaged.ores[Ore.tin], 0);
      expect(damaged.minersAt(0), 2);
      expect(damaged.minersAt(1), 0);
      expect(damaged.idleMiners, 0);
      expect(damaged.progressAt(0), 1);
      expect(damaged.progressAt(1), 0);
    });
  });

  group('mine upgrades', () {
    test('more miners go to the deepest depth', () {
      final progress = rich();
      expect(progress.buyMining(MiningUpgrade.nextDepth), isTrue);
      expect(progress.mine.minersAt(0), 1);
      expect(progress.buyMining(MiningUpgrade.miners), isTrue);
      expect(progress.mine.minerCount, 2);
      expect(progress.mine.minersAt(1), 1);
    });

    test(
      'prices move along the ores, and next depth takes the deepest ore',
      () {
        final progress = rich();
        // Each new ore also needs a lantern from the blacksmith.
        for (final ore in Ore.values) {
          progress.forge.bars[ore] = 1000;
        }
        while (progress.buySmithing(SmithingUpgrade.lantern)) {}
        for (final upgrade in MiningUpgrade.values) {
          var last = -1;
          while (progress.miningCostOf(upgrade) != null) {
            final cost = progress.miningCostOf(upgrade)!.single;
            expect(cost.resource, Resource.ore);
            expect(cost.ore!.index, greaterThanOrEqualTo(last));
            last = cost.ore!.index;
            if (upgrade == MiningUpgrade.nextDepth) {
              expect(cost.ore, Mine.oreAt(progress.unlockedDepths - 1));
            }
            expect(progress.buyMining(upgrade), isTrue);
          }
          expect(last, Ore.values.length - 1);
          expect(
            progress.miningLevelOf(upgrade),
            Progress.miningMaxLevel(upgrade),
          );
        }
        expect(progress.unlockedDepths, Mine.depthCount);
        expect(progress.mine.unlockedDepths, Mine.depthCount);
        expect(progress.mine.speed, greaterThan(1));
      },
    );

    test('an upgrade the player cannot afford is not bought', () {
      final progress = Progress();
      expect(progress.buyMining(MiningUpgrade.miners), isFalse);
      final price = progress.miningCostOf(MiningUpgrade.miners)!.single;
      progress.mine.ores[Ore.copper] = price.amount;
      expect(progress.buyMining(MiningUpgrade.miners), isTrue);
      expect(progress.mine.ores[Ore.copper], 0);
    });

    test('hero upgrades in the mine give stats the battle uses', () {
      final progress = rich();
      final battle = Battle();
      progress.applyTo(battle);
      expect(battle.critChance, 0);
      expect(battle.regeneration, 0);
      final interval = battle.attackInterval;

      for (final upgrade in MineHeroUpgrade.values) {
        expect(progress.buyMineHero(upgrade), isTrue);
      }
      progress.applyTo(battle);
      expect(
        battle.critChance,
        Balance.mineHeroSteps[MineHeroUpgrade.criticalHits],
      );
      expect(
        battle.regeneration,
        Balance.mineHeroSteps[MineHeroUpgrade.regeneration],
      );
      expect(battle.attackInterval, lessThan(interval));
    });

    test('hero upgrades in the mine go through every ore', () {
      final progress = rich();
      const upgrade = MineHeroUpgrade.criticalHits;
      final seen = <Ore>[];
      while (progress.mineHeroCostOf(upgrade) != null) {
        final ore = progress.mineHeroCostOf(upgrade)!.single.ore!;
        if (seen.isEmpty || seen.last != ore) {
          seen.add(ore);
        }
        expect(progress.buyMineHero(upgrade), isTrue);
      }
      expect(seen, Ore.values);
      expect(progress.mineHeroLevelOf(upgrade), Progress.mineHeroMaxLevel);
    });

    test('mine upgrades, hero upgrades and the mine are saved', () {
      final progress = rich()
        ..buyMining(MiningUpgrade.nextDepth)
        ..buyMining(MiningUpgrade.miners)
        ..buyMining(MiningUpgrade.diggingSpeed)
        ..buyMineHero(MineHeroUpgrade.regeneration);
      progress.mine.moveAllTo(0);
      final copy = Progress.fromJson(progress.toJson());
      expect(copy.toJson(), progress.toJson());
      expect(copy.mine.minersAt(0), 2);
      expect(copy.mine.speed, progress.mine.speed);

      // Levels beyond the highest are cut down.
      final damaged = Progress.fromJson({
        'mining': {'miners': 999, 'nextDepth': -3},
        'mineHero': {'attackSpeed': 999},
      });
      expect(
        damaged.miningLevelOf(MiningUpgrade.miners),
        Balance.minerCosts.length,
      );
      expect(damaged.miningLevelOf(MiningUpgrade.nextDepth), 0);
      expect(
        damaged.mineHeroLevelOf(MineHeroUpgrade.attackSpeed),
        Progress.mineHeroMaxLevel,
      );
      expect(damaged.mine.minerCount, damaged.minerCount);
    });
  });

  group('critical hits and regeneration', () {
    test('a critical hit does more damage', () {
      final battle = Battle(damage: 10)..critChance = 1;
      final hits = <double>[];
      battle.onEnemyHit = (enemy, damage) => hits.add(damage);
      battle.update(Balance.waveDelay + Balance.firstStrikeDelay + 0.2);
      expect(hits.first, 10 * Balance.criticalDamage);
    });

    test('without the upgrade there are no critical hits', () {
      final battle = Battle(damage: 1, random: Random(1));
      final hits = <double>[];
      battle.onEnemyHit = (enemy, damage) => hits.add(damage);
      battle.update(30);
      expect(hits, isNotEmpty);
      expect(hits.every((damage) => damage == 1), isTrue);
    });

    test('regeneration brings health back, up to the maximum', () {
      final battle = Battle(maxHealth: 100)
        ..health = 50
        ..regeneration = 0.1;
      // Long enough between waves that no enemy attacks yet.
      battle.update(0.5);
      expect(battle.health, closeTo(55, 1e-6));
      battle.update(100);
      expect(battle.health, lessThanOrEqualTo(100));
    });
  });

  test('the miners dig while away, once the mine is open', () {
    Progress withLevel(int level) {
      final progress = Progress();
      for (var l = 1; l < level; l++) {
        progress.experience += PlayerLevel.neededFor(l);
      }
      return progress;
    }

    OfflineReport away(Progress progress) => playOffline(
      progress: progress,
      battle: Battle(),
      away: const Duration(hours: 2),
      random: Random(1),
    )!;

    final closed = withLevel(Balance.mineLevel - 1);
    expect(away(closed).ores[Ore.copper], 0);

    final open = withLevel(Balance.mineLevel);
    final report = away(open);
    // Two hours at half speed, with one miner at the first depth.
    final expected = (3600 / Mine.secondsAt(0)).floor() * Mine.haulAt(0);
    expect(report.ores[Ore.copper], expected);
    expect(open.mine.ores[Ore.copper], expected);
  });
}
