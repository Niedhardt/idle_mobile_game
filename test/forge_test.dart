import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/forge.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/mine.dart';
import 'package:idle_mobile_game/game/model/offline.dart';
import 'package:idle_mobile_game/game/model/ore.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';

void main() {
  Forge forgeWith({int ore = 100, int orbs = 10, int forges = 1}) => Forge(
    ores: {for (final o in Ore.values) o: ore},
    orbs: {for (final m in GameMaterial.values) m: orbs},
    forges: forges,
    unlockedBars: Ore.values.length,
  );

  final copper = Balance.bars[Ore.copper]!;

  group('the forge', () {
    test('a bar takes the ore and the orb at the same place in the order', () {
      expect(Forge.orbFor(Ore.copper), GameMaterial.values.first);
      expect(Forge.orbFor(Ore.mithril), GameMaterial.values.last);
      for (final ore in Ore.values) {
        expect(Balance.bars[ore], isNotNull);
      }
    });

    test('nothing is smelted before a bar is picked', () {
      final forge = forgeWith();
      forge.update(copper.seconds * 10);
      expect(forge.bars[Ore.copper], 0);
      expect(forge.ores[Ore.copper], 100);
    });

    test('smelting pays when a bar starts and gives it when done', () {
      final forge = forgeWith();
      final orb = Forge.orbFor(Ore.copper);
      forge.select(Ore.copper);
      expect(forge.ores[Ore.copper], 100 - copper.ore);
      expect(forge.orbs[orb], 9);
      expect(forge.isSmelting(0), isTrue);

      forge.update(copper.seconds / 2);
      expect(forge.fractionOf(0), closeTo(0.5, 1e-9));
      expect(forge.secondsLeft(0), closeTo(copper.seconds / 2, 1e-9));
      forge.update(copper.seconds / 2);
      expect(forge.bars[Ore.copper], 1);
      // The next bar started at once.
      expect(forge.ores[Ore.copper], 100 - 2 * copper.ore);
    });

    test('a long update makes several bars, until the ore runs out', () {
      final forge = forgeWith(ore: copper.ore * 3, forges: 2);
      forge.select(Ore.copper);
      forge.update(copper.seconds * 10);
      expect(forge.bars[Ore.copper], 3);
      expect(forge.ores[Ore.copper], 0);
      expect(forge.isSmelting(0), isFalse);
      expect(forge.isSmelting(1), isFalse);
    });

    test('speed makes bars faster, and tapping helps', () {
      final forge = forgeWith()..speed = 2;
      forge.select(Ore.copper);
      forge.update(copper.seconds / 2);
      expect(forge.bars[Ore.copper], 1);

      final before = forge.fractionOf(0);
      forge.help();
      expect(
        forge.fractionOf(0),
        closeTo(before + Balance.smeltTapShare, 1e-9),
      );
    });

    test('stopping gives back the ore and orbs of bars not done', () {
      final forge = forgeWith(forges: 2);
      forge.select(Ore.copper);
      forge.update(copper.seconds / 2);
      forge.stop();
      expect(forge.selected, isNull);
      expect(forge.ores[Ore.copper], 100);
      expect(forge.orbs[Forge.orbFor(Ore.copper)], 10);
      expect(forge.isSmelting(0), isFalse);
    });

    test('switching bars gives back the old one and starts the new one', () {
      final forge = forgeWith();
      forge.select(Ore.copper);
      forge.select(Ore.tin);
      expect(forge.ores[Ore.copper], 100);
      expect(forge.ores[Ore.tin], 100 - Balance.bars[Ore.tin]!.ore);
    });

    test('bars of ores the mine has not reached cannot be picked', () {
      final forge = forgeWith()..unlockedBars = 1;
      forge.select(Ore.tin);
      expect(forge.selected, isNull);
      expect(forge.isUnlocked(Ore.copper), isTrue);
      expect(forge.isUnlocked(Ore.tin), isFalse);
    });

    test('the forge is saved, and a damaged save is corrected', () {
      final forge = forgeWith(forges: 2);
      forge.select(Ore.copper);
      forge.update(copper.seconds * 1.25);
      final json = forge.toJson();

      final loaded = Forge.fromJson(
        json,
        ores: forge.ores,
        orbs: forge.orbs,
        forges: 2,
        unlockedBars: Ore.values.length,
      );
      expect(loaded.bars, forge.bars);
      expect(loaded.selected, Ore.copper);
      expect(loaded.fractionOf(0), closeTo(forge.fractionOf(0), 1e-9));

      final damaged = Forge.fromJson(
        {
          'bars': {'copper': -4, 'tin': 'x'},
          'selected': 'tin',
          'forges': [1e9, 'x'],
        },
        ores: forge.ores,
        orbs: forge.orbs,
      );
      expect(damaged.bars[Ore.copper], 0);
      expect(damaged.bars[Ore.tin], 0);
      // Tin is not unlocked, so nothing is being made.
      expect(damaged.selected, isNull);
      expect(damaged.isSmelting(0), isFalse);
    });
  });

  group('smithing upgrades', () {
    /// A player with plenty of every bar.
    Progress rich() {
      final progress = Progress();
      for (final ore in Ore.values) {
        progress.forge.bars[ore] = 1000000;
        progress.mine.ores[ore] = 1000000;
      }
      return progress;
    }

    test('prices go along the bars, and every upgrade has a top level', () {
      final progress = rich();
      for (final upgrade in SmithingUpgrade.values) {
        var level = 0;
        Ore? last;
        while (progress.smithingCostOf(upgrade) != null) {
          final cost = progress.smithingCostOf(upgrade)!.single;
          expect(cost.resource, Resource.bar);
          if (last != null) {
            expect(cost.ore!.index, greaterThanOrEqualTo(last.index));
          }
          last = cost.ore;
          expect(progress.buySmithing(upgrade), isTrue);
          level++;
        }
        expect(level, Progress.smithingMaxLevel(upgrade));
        expect(progress.buySmithing(upgrade), isFalse);
      }
      expect(progress.smithingLevelOf(SmithingUpgrade.lantern), 7);
      expect(progress.forgeCount, 1 + Balance.forgeCosts.length);
      expect(progress.forge.forgeCount, progress.forgeCount);
    });

    test('buying takes the bars', () {
      final progress = Progress();
      expect(progress.buySmithing(SmithingUpgrade.pickaxe), isFalse);
      final cost = progress.smithingCostOf(SmithingUpgrade.pickaxe)!.single;
      progress.forge.bars[cost.ore!] = cost.amount;
      expect(progress.buySmithing(SmithingUpgrade.pickaxe), isTrue);
      expect(progress.forge.bars[cost.ore!], 0);
    });

    test('the first depth of each new ore needs a lantern', () {
      final progress = rich();
      for (var i = 1; i < Balance.depthsPerOre; i++) {
        expect(progress.buyMining(MiningUpgrade.nextDepth), isTrue);
      }
      expect(progress.unlockedDepths, Balance.depthsPerOre);
      expect(progress.lanternNeeded, Ore.copper);
      expect(progress.buyMining(MiningUpgrade.nextDepth), isFalse);

      expect(progress.buySmithing(SmithingUpgrade.lantern), isTrue);
      expect(progress.lanternNeeded, isNull);
      expect(progress.buyMining(MiningUpgrade.nextDepth), isTrue);
      expect(Mine.oreAt(progress.unlockedDepths - 1), Ore.tin);
      // Reaching tin lets the forge make tin bars.
      expect(progress.forge.isUnlocked(Ore.tin), isTrue);
    });

    test('the pickaxe digs faster, and smelting speed smelts faster', () {
      final progress = rich();
      final speed = progress.mine.speed;
      progress.buySmithing(SmithingUpgrade.pickaxe);
      expect(
        progress.mine.speed,
        closeTo(
          speed * (1 + Balance.smithingSteps[SmithingUpgrade.pickaxe]!),
          1e-9,
        ),
      );
      progress.buySmithing(SmithingUpgrade.smeltingSpeed);
      expect(
        progress.forge.speed,
        closeTo(
          1 + Balance.smithingSteps[SmithingUpgrade.smeltingSpeed]!,
          1e-9,
        ),
      );
    });

    test('the sword adds damage and the armour adds health', () {
      final progress = rich();
      final battle = Battle();
      progress.applyTo(battle);
      final damage = battle.damage;
      final health = battle.maxHealth;
      progress.buySmithing(SmithingUpgrade.weapon);
      progress.buySmithing(SmithingUpgrade.armour);
      progress.applyTo(battle);
      expect(
        battle.damage,
        closeTo(
          damage * (1 + Balance.smithingSteps[SmithingUpgrade.weapon]!),
          1e-9,
        ),
      );
      expect(
        battle.maxHealth,
        closeTo(
          health * (1 + Balance.smithingSteps[SmithingUpgrade.armour]!),
          1e-9,
        ),
      );
    });

    test('smithing and the forge are saved', () {
      final progress = rich();
      progress.buySmithing(SmithingUpgrade.forges);
      progress.buySmithing(SmithingUpgrade.weapon);
      progress.forge.select(Ore.copper);
      final loaded = Progress.fromJson(progress.toJson());
      expect(loaded.smithingLevelOf(SmithingUpgrade.forges), 1);
      expect(loaded.smithingLevelOf(SmithingUpgrade.weapon), 1);
      expect(loaded.forge.forgeCount, 2);
      expect(loaded.forge.selected, Ore.copper);
      expect(loaded.forge.bars, progress.forge.bars);
      // The forge pays from the same ore and orbs as the mine and the circles.
      expect(identical(loaded.forge.ores, loaded.mine.ores), isTrue);
      expect(identical(loaded.forge.orbs, loaded.transmuter.orbs), isTrue);
    });

    test('the forges keep smelting while the player is away', () {
      final progress = Progress();
      for (var level = 1; level < Balance.mineLevel; level++) {
        progress.experience += PlayerLevel.neededFor(level);
      }
      progress.mine.ores[Ore.copper] = copper.ore * 2;
      progress.transmuter.orbs[Forge.orbFor(Ore.copper)] = 2;
      progress.forge.select(Ore.copper);
      final battle = Battle();
      progress.applyTo(battle);
      final report = playOffline(
        progress: progress,
        battle: battle,
        away: const Duration(hours: 1),
        random: Random(1),
      )!;
      expect(report.bars[Ore.copper], 2);
      expect(progress.forge.bars[Ore.copper], 2);
    });
  });
}
