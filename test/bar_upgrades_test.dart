import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/monster.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';

void main() {
  /// A player with plenty of every material and bar.
  Progress rich() {
    final progress = Progress();
    for (final material in GameMaterial.values) {
      progress.materials[material] = 1 << 20;
    }
    for (final color in SlimeColor.values) {
      progress.transmuter.bars[color] = 1 << 20;
    }
    return progress;
  }

  group('transmutationist upgrades', () {
    test('the first levels cost materials, later levels cost bars', () {
      for (final costs in Balance.transmuteUpgrades.values) {
        final firstBar = costs.indexWhere((c) => c.resource == Resource.bar);
        if (firstBar >= 0) {
          expect(
            costs.skip(firstBar).every((c) => c.resource == Resource.bar),
            isTrue,
          );
        }
      }
      expect(
        Balance
            .transmuteUpgrades[TransmuteUpgrade.transmutingSpeed]!
            .first
            .resource,
        Resource.material,
      );
    });

    test('buying pays the price and stops at the last level', () {
      final progress = Progress();
      const upgrade = TransmuteUpgrade.transmutingSpeed;
      final first = progress.transmuteCostOf(upgrade)!;
      expect(progress.buyTransmute(upgrade), isFalse, reason: 'no materials');

      progress.materials[first.material!] = first.amount;
      expect(progress.buyTransmute(upgrade), isTrue);
      expect(progress.materials[first.material], 0);
      expect(progress.transmuteLevelOf(upgrade), 1);

      final all = rich();
      final levels = Balance.transmuteUpgrades[upgrade]!.length;
      for (var i = 0; i < levels; i++) {
        expect(all.buyTransmute(upgrade), isTrue);
      }
      expect(all.transmuteCostOf(upgrade), isNull);
      expect(all.buyTransmute(upgrade), isFalse);
    });

    test('the next bar unlocks the next colour in the circles', () {
      final progress = rich();
      expect(progress.transmuter.isUnlocked(SlimeColor.blue), isFalse);
      progress.buyTransmute(TransmuteUpgrade.nextBar);
      expect(progress.transmuter.isUnlocked(SlimeColor.blue), isTrue);
      expect(progress.transmuter.isUnlocked(SlimeColor.red), isFalse);
      progress.transmuter.select(SlimeColor.blue);
      expect(progress.transmuter.selected, SlimeColor.blue);
    });

    test('more circles transmute several bars at once', () {
      final progress = rich()..buyTransmute(TransmuteUpgrade.circles);
      final transmuter = progress.transmuter..bars[SlimeColor.green] = 0;
      expect(transmuter.circleCount, 2);
      transmuter
        ..select(SlimeColor.green)
        ..update(Balance.bars[SlimeColor.green]!.seconds);
      expect(transmuter.bars[SlimeColor.green], 2);
    });

    test('transmuting speed makes bars take less time', () {
      final progress = rich()..buyTransmute(TransmuteUpgrade.transmutingSpeed);
      final seconds = Balance.bars[SlimeColor.green]!.seconds;
      progress.transmuter.select(SlimeColor.green);
      expect(
        progress.transmuter.secondsLeft(0),
        closeTo(seconds / (1 + Balance.transmutingSpeedStep), 1e-9),
      );
    });
  });

  group('hero upgrades', () {
    test('prices move through the colours of bar', () {
      final progress = rich();
      const upgrade = HeroUpgrade.damage;
      final seen = <SlimeColor>[];
      while (progress.heroCostOf(upgrade) != null) {
        final cost = progress.heroCostOf(upgrade)!;
        expect(cost.resource, Resource.bar);
        if (seen.isEmpty || seen.last != cost.color) {
          seen.add(cost.color);
        }
        expect(progress.buyHero(upgrade), isTrue);
      }
      expect(seen, SlimeColor.values);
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

  test('upgrade levels are saved and corrected when damaged', () {
    final progress = rich()
      ..buyTransmute(TransmuteUpgrade.circles)
      ..buyTransmute(TransmuteUpgrade.nextBar)
      ..buyHero(HeroUpgrade.fingerSize);
    progress.transmuter.select(SlimeColor.blue);
    final copy = Progress.fromJson(progress.toJson());
    expect(copy.toJson(), progress.toJson());
    expect(copy.transmuter.circleCount, 2);
    expect(copy.transmuter.selected, SlimeColor.blue);

    final damaged = Progress.fromJson({
      'transmutationist': {'circles': 99, 'nextBar': -3},
      'hero': {'damage': 1000},
    });
    expect(
      damaged.transmuteLevelOf(TransmuteUpgrade.circles),
      Balance.transmuteUpgrades[TransmuteUpgrade.circles]!.length,
    );
    expect(damaged.transmuteLevelOf(TransmuteUpgrade.nextBar), 0);
    expect(damaged.heroLevelOf(HeroUpgrade.damage), Progress.heroMaxLevel);
  });

  test('a save from the blacksmith keeps its upgrades and bars', () {
    final progress = Progress.fromJson({
      'blacksmith': {'smeltingSpeed': 4, 'nextBar': 1, 'furnaces': 1},
      'smelter': {
        'bars': {'green': 7},
        'selected': 'blue',
        'furnaces': [12.5, null],
      },
    });
    expect(progress.transmuteLevelOf(TransmuteUpgrade.transmutingSpeed), 4);
    expect(progress.transmuteLevelOf(TransmuteUpgrade.nextBar), 1);
    expect(progress.transmuteLevelOf(TransmuteUpgrade.circles), 1);
    expect(progress.transmuter.bars[SlimeColor.green], 7);
    expect(progress.transmuter.selected, SlimeColor.blue);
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
