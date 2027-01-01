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
      progress.smelter.bars[color] = 1 << 20;
    }
    return progress;
  }

  group('blacksmith upgrades', () {
    test('the first levels cost materials, later levels cost bars', () {
      for (final costs in Balance.blacksmithUpgrades.values) {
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
            .blacksmithUpgrades[BlacksmithUpgrade.smeltingSpeed]!
            .first
            .resource,
        Resource.material,
      );
    });

    test('buying pays the price and stops at the last level', () {
      final progress = Progress();
      const upgrade = BlacksmithUpgrade.smeltingSpeed;
      final first = progress.blacksmithCostOf(upgrade)!;
      expect(progress.buyBlacksmith(upgrade), isFalse, reason: 'no materials');

      progress.materials[first.material!] = first.amount;
      expect(progress.buyBlacksmith(upgrade), isTrue);
      expect(progress.materials[first.material], 0);
      expect(progress.blacksmithLevelOf(upgrade), 1);

      final all = rich();
      final levels = Balance.blacksmithUpgrades[upgrade]!.length;
      for (var i = 0; i < levels; i++) {
        expect(all.buyBlacksmith(upgrade), isTrue);
      }
      expect(all.blacksmithCostOf(upgrade), isNull);
      expect(all.buyBlacksmith(upgrade), isFalse);
    });

    test('the next bar unlocks the next colour in the furnace', () {
      final progress = rich();
      expect(progress.smelter.isUnlocked(SlimeColor.blue), isFalse);
      progress.buyBlacksmith(BlacksmithUpgrade.nextBar);
      expect(progress.smelter.isUnlocked(SlimeColor.blue), isTrue);
      expect(progress.smelter.isUnlocked(SlimeColor.red), isFalse);
      progress.smelter.select(SlimeColor.blue);
      expect(progress.smelter.selected, SlimeColor.blue);
    });

    test('more furnaces smelt several bars at once', () {
      final progress = rich()..buyBlacksmith(BlacksmithUpgrade.furnaces);
      final smelter = progress.smelter..bars[SlimeColor.green] = 0;
      expect(smelter.furnaceCount, 2);
      smelter
        ..select(SlimeColor.green)
        ..update(Balance.bars[SlimeColor.green]!.seconds);
      expect(smelter.bars[SlimeColor.green], 2);
    });

    test('smelting speed makes bars take less time', () {
      final progress = rich()..buyBlacksmith(BlacksmithUpgrade.smeltingSpeed);
      final seconds = Balance.bars[SlimeColor.green]!.seconds;
      progress.smelter.select(SlimeColor.green);
      expect(
        progress.smelter.secondsLeft(0),
        closeTo(seconds / (1 + Balance.smeltingSpeedStep), 1e-9),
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
      ..buyBlacksmith(BlacksmithUpgrade.furnaces)
      ..buyBlacksmith(BlacksmithUpgrade.nextBar)
      ..buyHero(HeroUpgrade.fingerSize);
    progress.smelter.select(SlimeColor.blue);
    final copy = Progress.fromJson(progress.toJson());
    expect(copy.toJson(), progress.toJson());
    expect(copy.smelter.furnaceCount, 2);
    expect(copy.smelter.selected, SlimeColor.blue);

    final damaged = Progress.fromJson({
      'blacksmith': {'furnaces': 99, 'nextBar': -3},
      'hero': {'damage': 1000},
    });
    expect(
      damaged.blacksmithLevelOf(BlacksmithUpgrade.furnaces),
      Balance.blacksmithUpgrades[BlacksmithUpgrade.furnaces]!.length,
    );
    expect(damaged.blacksmithLevelOf(BlacksmithUpgrade.nextBar), 0);
    expect(damaged.heroLevelOf(HeroUpgrade.damage), Progress.heroMaxLevel);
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
