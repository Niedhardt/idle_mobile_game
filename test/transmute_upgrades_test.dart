import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/monster.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';

void main() {
  /// A player with plenty of every material and orb.
  Progress rich() {
    final progress = Progress();
    for (final material in GameMaterial.values) {
      progress.materials[material] = 1 << 20;
      progress.transmuter.orbs[material] = 1 << 20;
    }
    return progress;
  }

  group('transmutationist upgrades', () {
    test('the first levels cost materials, later levels cost orbs', () {
      bool orbs(Price price) =>
          price.every((cost) => cost.resource == Resource.orb);
      for (final prices in Balance.transmuteUpgrades.values) {
        final firstOrbs = prices.indexWhere(orbs);
        if (firstOrbs >= 0) {
          expect(prices.skip(firstOrbs).every(orbs), isTrue);
        }
      }
      expect(
        Balance
            .transmuteUpgrades[TransmuteUpgrade.transmutingSpeed]!
            .first
            .single
            .resource,
        Resource.material,
      );
    });

    test('prices move along the orbs in the order they unlock', () {
      for (final prices in Balance.transmuteUpgrades.values) {
        var last = -1;
        for (final price in prices) {
          final cost = price.single;
          if (cost.resource == Resource.orb) {
            expect(cost.material.index, greaterThanOrEqualTo(last));
            last = cost.material.index;
          }
        }
      }
    });

    test('buying pays the price and stops at the last level', () {
      final progress = Progress();
      const upgrade = TransmuteUpgrade.transmutingSpeed;
      final first = progress.transmuteCostOf(upgrade)!;
      expect(progress.buyTransmute(upgrade), isFalse, reason: 'no materials');

      progress.materials[first.single.material] = first.single.amount;
      expect(progress.buyTransmute(upgrade), isTrue);
      expect(progress.materials[first.single.material], 0);
      expect(progress.transmuteLevelOf(upgrade), 1);

      final all = rich();
      final levels = Balance.transmuteUpgrades[upgrade]!.length;
      for (var i = 0; i < levels; i++) {
        expect(all.buyTransmute(upgrade), isTrue);
      }
      expect(all.transmuteCostOf(upgrade), isNull);
      expect(all.buyTransmute(upgrade), isFalse);
    });

    test('orbs unlock one at a time: all gel orbs, then wing orbs', () {
      final progress = rich();
      expect(progress.transmuter.isUnlocked(GameMaterial.blueGel), isFalse);
      progress.buyTransmute(TransmuteUpgrade.nextOrb);
      expect(progress.transmuter.isUnlocked(GameMaterial.blueGel), isTrue);
      expect(progress.transmuter.isUnlocked(GameMaterial.redGel), isFalse);
      expect(progress.transmuter.isUnlocked(GameMaterial.greenWing), isFalse);
      progress.transmuter.select(GameMaterial.blueGel);
      expect(progress.transmuter.selected, GameMaterial.blueGel);

      // Green wing orbs come after purple gel orbs.
      progress
        ..buyTransmute(TransmuteUpgrade.nextOrb)
        ..buyTransmute(TransmuteUpgrade.nextOrb);
      expect(progress.transmuter.isUnlocked(GameMaterial.purpleGel), isTrue);
      expect(progress.transmuter.isUnlocked(GameMaterial.greenWing), isFalse);
      progress.buyTransmute(TransmuteUpgrade.nextOrb);
      expect(progress.transmuter.isUnlocked(GameMaterial.greenWing), isTrue);
      expect(
        Balance.transmuteUpgrades[TransmuteUpgrade.nextOrb]!.length,
        GameMaterial.values.length - 1,
      );
    });

    test('fewer materials makes orbs cheaper', () {
      final progress = rich();
      final before = progress.transmuter.materialsFor(GameMaterial.greenGel);
      progress.buyTransmute(TransmuteUpgrade.fewerMaterials);
      expect(
        progress.transmuter.materialsFor(GameMaterial.greenGel),
        (before * (1 - Balance.fewerMaterialsStep)).round(),
      );
    });

    test('more circles transmute several orbs at once', () {
      final progress = rich()..buyTransmute(TransmuteUpgrade.circles);
      final transmuter = progress.transmuter..orbs[GameMaterial.greenGel] = 0;
      expect(transmuter.circleCount, 2);
      transmuter
        ..select(GameMaterial.greenGel)
        ..update(Balance.orbs[GameMaterial.greenGel]!.seconds);
      expect(transmuter.orbs[GameMaterial.greenGel], 2);
    });

    test('transmuting speed makes orbs take less time', () {
      final progress = rich()..buyTransmute(TransmuteUpgrade.transmutingSpeed);
      final seconds = Balance.orbs[GameMaterial.greenGel]!.seconds;
      progress.transmuter.select(GameMaterial.greenGel);
      expect(
        progress.transmuter.secondsLeft(0),
        closeTo(seconds / (1 + Balance.transmutingSpeedStep), 1e-9),
      );
    });
  });

  group('hero upgrades', () {
    test('prices move through every orb, in the order they unlock', () {
      final progress = rich();
      const upgrade = HeroUpgrade.damage;
      final seen = <GameMaterial>[];
      while (progress.heroCostOf(upgrade) != null) {
        final cost = progress.heroCostOf(upgrade)!.single;
        expect(cost.resource, Resource.orb);
        if (seen.isEmpty || seen.last != cost.material) {
          seen.add(cost.material);
        }
        expect(progress.buyHero(upgrade), isTrue);
      }
      expect(seen, GameMaterial.values);
      expect(progress.heroLevelOf(upgrade), Progress.heroMaxLevel);
    });

    test('more gold and more materials add to the drops', () {
      final progress = rich()
        ..kills = 100
        ..buyHero(HeroUpgrade.gold);
      for (var i = 0; i < 4; i++) {
        progress.buyHero(HeroUpgrade.materials);
      }
      final slime = Balance.monsters[Monster.purpleSlime]!;
      final gel =
          slime.materials *
          (1 + 4 * Balance.heroUpgradeSteps[HeroUpgrade.materials]!);
      progress.materials[GameMaterial.purpleGel] = 0;
      final gold = progress.collectDrops(Monster.purpleSlime, _AlwaysLow());
      expect(
        gold,
        (slime.gold * (1 + Balance.heroUpgradeSteps[HeroUpgrade.gold]!))
            .round(),
      );
      // Every roll succeeds, so a share of one more always rounds up.
      expect(progress.materials[GameMaterial.purpleGel], gel.ceil());
      expect(gel, isNot(gel.roundToDouble()), reason: 'tests the rounding');
    });

    test('the finger values start at the balance values', () {
      expect(
        Progress().heroValueOf(HeroUpgrade.fingerDamage),
        Balance.fingerDamageShare,
      );
      expect(
        Progress().heroValueOf(HeroUpgrade.fingerSize),
        Balance.fingerRadius,
      );
      expect(Progress().heroValueOf(HeroUpgrade.damage), 1);
    });
  });

  test('a save from before orbs keeps its bars as gel orbs', () {
    final progress = Progress.fromJson({
      'transmutationist': {'transmutingSpeed': 2, 'nextBar': 2, 'circles': 0},
      'transmuter': {
        'bars': {'green': 4, 'red': 1},
        'selected': 'red',
        'circles': [5],
      },
    });
    expect(progress.transmuteLevelOf(TransmuteUpgrade.nextOrb), 2);
    expect(progress.transmuter.orbs[GameMaterial.greenGel], 4);
    expect(progress.transmuter.orbs[GameMaterial.redGel], 1);
    expect(progress.transmuter.selected, GameMaterial.redGel);
    expect(progress.transmuter.isTransmuting(0), isTrue);
  });

  test('a save from version 9 keeps its next colour level as next orb', () {
    final progress = Progress.fromJson({
      'transmutationist': {'nextColour': 2},
    });
    expect(progress.transmuteLevelOf(TransmuteUpgrade.nextOrb), 2);
    expect(progress.unlockedOrbs, 3);
  });

  test('upgrade levels are saved and corrected when damaged', () {
    final progress = rich()
      ..buyTransmute(TransmuteUpgrade.circles)
      ..buyTransmute(TransmuteUpgrade.nextOrb)
      ..buyTransmute(TransmuteUpgrade.fewerMaterials)
      ..buyHero(HeroUpgrade.fingerSize);
    progress.transmuter.select(GameMaterial.blueGel);
    final copy = Progress.fromJson(progress.toJson());
    expect(copy.toJson(), progress.toJson());
    expect(copy.transmuter.circleCount, 2);
    expect(copy.transmuter.selected, GameMaterial.blueGel);
    expect(copy.transmuter.materialShare, progress.transmuter.materialShare);

    final damaged = Progress.fromJson({
      'transmutationist': {'circles': 99, 'nextBar': -3},
      'hero': {'damage': 1000},
    });
    expect(
      damaged.transmuteLevelOf(TransmuteUpgrade.circles),
      Balance.transmuteUpgrades[TransmuteUpgrade.circles]!.length,
    );
    expect(damaged.transmuteLevelOf(TransmuteUpgrade.nextOrb), 0);
    expect(damaged.heroLevelOf(HeroUpgrade.damage), Progress.heroMaxLevel);
  });

  test('a save from the blacksmith keeps its upgrades, and bars as orbs', () {
    final progress = Progress.fromJson({
      'blacksmith': {'smeltingSpeed': 4, 'nextBar': 1, 'furnaces': 1},
      'smelter': {
        'bars': {'green': 7},
        'selected': 'blue',
        'furnaces': [12.5, null],
      },
    });
    expect(progress.transmuteLevelOf(TransmuteUpgrade.transmutingSpeed), 4);
    expect(progress.transmuteLevelOf(TransmuteUpgrade.nextOrb), 1);
    expect(progress.transmuteLevelOf(TransmuteUpgrade.circles), 1);
    expect(progress.transmuter.orbs[GameMaterial.greenGel], 7);
    expect(progress.transmuter.selected, GameMaterial.blueGel);
    expect(progress.transmuter.isTransmuting(0), isTrue);
    expect(progress.toJson().containsKey('blacksmith'), isFalse);
  });
}

/// Every roll succeeds.
class _AlwaysLow implements Random {
  @override
  double nextDouble() => 0;

  @override
  bool nextBool() => true;

  @override
  int nextInt(int max) => 0;
}
