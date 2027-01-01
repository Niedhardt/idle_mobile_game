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
  group('events', () {
    test('happen now and then, and at most a few wait', () {
      final mine = Mine(random: Random(1));
      final told = <MineEvent>[];
      mine.onEvent = told.add;
      mine.update(Balance.eventInterval * 0.49);
      expect(mine.events, isEmpty);
      mine.update(Balance.eventInterval * 100);
      expect(mine.events.length, Balance.maxWaitingEvents);
      expect(told, mine.events);
    });

    test('that happen while away are not told about, but wait', () {
      final mine = Mine(random: Random(2));
      final told = <MineEvent>[];
      mine.onEvent = told.add;
      mine.update(Balance.eventInterval * 10, away: true);
      expect(mine.events.length, Balance.maxWaitingEvents);
      expect(told, isEmpty);
    });

    test('are saved, and unknown ones are left out', () {
      final mine = Mine()
        ..startEvent(MineEvent.treasureCart)
        ..startEvent(MineEvent.gemCave)
        ..kittenSeconds = 60;
      final copy = Mine.fromJson(mine.toJson());
      expect(copy.toJson(), mine.toJson());

      final damaged = Mine.fromJson({
        'events': ['gemCave', 'dragon', 7, 'friendlyMole'],
        'kitten': -4,
        'mole': 'long',
      });
      expect(damaged.events, [MineEvent.gemCave, MineEvent.friendlyMole]);
      expect(damaged.kittenSeconds, 0);
      expect(damaged.moleSeconds, 0);
    });

    test('a gem cave gives ore of the deepest depth', () {
      final progress = Progress();
      progress.mine.startEvent(MineEvent.gemCave);
      final reward = progress.finishEvent(MineEvent.gemCave, Random(1));
      final amount = Balance.gems * Balance.gemHauls * Mine.haulAt(0);
      expect(reward.ore, Ore.copper);
      expect(reward.amount, amount);
      expect(progress.mine.ores[Ore.copper], amount);
      expect(progress.mine.events, isEmpty);
    });

    test('the kitten digs at the deepest depth for a while', () {
      final mine = Mine(unlockedDepths: 2)..moveAllTo(0);
      expect(mine.diggersAt(1), 0);
      mine.addKitten();
      expect(mine.diggersAt(1), 1);
      // The kitten stops in the middle of a long update.
      final time = Balance.kittenSeconds + 10 * Mine.secondsAt(1);
      mine.update(time);
      expect(mine.kittenSeconds, 0);
      expect(mine.diggersAt(1), 0);
      // The miner at the first depth digs copper too.
      final miner = (time / Mine.secondsAt(0)).floor() * Mine.haulAt(0);
      final kitten =
          (Balance.kittenSeconds / Mine.secondsAt(1)).floor() * Mine.haulAt(1);
      expect(mine.ores[Ore.copper], miner + kitten);
    });

    test('the mole makes digging twice as fast for a while', () {
      final mine = Mine()..addMole();
      expect(mine.digSpeed, Balance.moleSpeed);
      mine.update(Balance.moleSeconds + Balance.moleSeconds);
      expect(mine.moleSeconds, 0);
      expect(mine.digSpeed, 1);
      // Twice as fast for the first half, then normal.
      final hauls =
          (Balance.moleSeconds * (Balance.moleSpeed + 1) / Mine.secondsAt(0))
              .floor();
      expect(mine.ores[Ore.copper], hauls * Mine.haulAt(0));
    });

    test('a treasure cart gives gold or orbs of the newest orb', () {
      final progress = Progress()..experience = 100000;
      final rewards = [
        for (var seed = 0; seed < 20; seed++)
          progress.finishEvent(MineEvent.treasureCart, Random(seed)),
      ];
      final level = progress.playerLevel.level;
      expect(
        rewards.where(
          (r) => r.gold == Balance.treasureGoldPerLevel * level * level,
        ),
        isNotEmpty,
      );
      final orbs = rewards.where((r) => r.orb != null);
      expect(orbs, isNotEmpty);
      expect(orbs.first.orb, GameMaterial.greenGel);
      expect(
        progress.transmuter.orbs[GameMaterial.greenGel],
        orbs.length * Balance.treasureOrbs,
      );
      expect(
        progress.gold,
        (rewards.length - orbs.length) *
            Balance.treasureGoldPerLevel *
            level *
            level,
      );
    });

    test('wait while away, and the welcome back counts them', () {
      final progress = Progress();
      for (var level = 1; level < Balance.mineLevel; level++) {
        progress.experience += PlayerLevel.neededFor(level);
      }
      final report = playOffline(
        progress: progress,
        battle: Battle(),
        away: const Duration(hours: 24),
        random: Random(1),
      )!;
      expect(report.mineEvents, Balance.maxWaitingEvents);
      expect(progress.mine.events.length, Balance.maxWaitingEvents);
    });
  });

  group('rich veins', () {
    test('appear only while the player watches the mine', () {
      final mine = Mine(random: Random(1));
      mine.update(Balance.veinInterval * 10);
      expect(mine.vein, isNull);
      mine
        ..watching = true
        ..update(Balance.veinInterval * 1.6);
      expect(mine.vein, isNotNull);
    });

    test('fade when not tapped', () {
      final mine = Mine()..startVein();
      mine.update(Balance.veinSeconds - 1);
      expect(mine.vein, isNotNull);
      mine.update(1);
      expect(mine.vein, isNull);
    });

    test('break after a few taps, for ore of the deepest depth', () {
      final mine = Mine(unlockedDepths: 3)..startVein();
      for (var i = 1; i < Balance.veinTaps; i++) {
        expect(mine.tapVein(), isNull);
      }
      final amount = Balance.veinHauls * Mine.haulAt(2);
      expect(mine.tapVein(), amount);
      expect(mine.vein, isNull);
      expect(mine.ores[Ore.copper], amount);
      expect(mine.tapVein(), isNull);
    });

    test('come more often with the upgrade, one level for each ore', () {
      final progress = Progress();
      for (final ore in Ore.values) {
        progress.mine.ores[ore] = 100000;
      }
      final seen = <Ore>[];
      while (progress.miningCostOf(MiningUpgrade.richVeins) != null) {
        seen.add(progress.miningCostOf(MiningUpgrade.richVeins)!.single.ore!);
        final before = progress.mine.veinInterval;
        expect(progress.buyMining(MiningUpgrade.richVeins), isTrue);
        expect(progress.mine.veinInterval, lessThan(before));
      }
      expect(seen, Ore.values);
    });
  });
}
