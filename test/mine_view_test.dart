import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/mine.dart';
import 'package:idle_mobile_game/game/model/ore.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/unlock.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/ui/mine_view.dart';
import 'package:idle_mobile_game/game/ui/popup.dart';
import 'package:idle_mobile_game/game/ui/resources_popup.dart';
import 'package:idle_mobile_game/game/ui/unlock_popup.dart';
import 'package:idle_mobile_game/game/ui/welcome_back_popup.dart';

void main() {
  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump(const Duration(milliseconds: 100));
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<FitText>(find.byKey(ValueKey(key))).text;

  String plainTextOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(ValueKey(key))).data!;

  /// A game where the mine was just unlocked, and Go in its unlock popup
  /// opened it. The transmutationist's popup, which comes first, is put off.
  Future<IdleGame> openMine(WidgetTester tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    for (var level = 1; level < Balance.mineLevel; level++) {
      game.progress.experience += PlayerLevel.neededFor(level);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.shownUnlock, Unlock.transmutationist);
    await tapKey(tester, 'unlock-later');
    expect(game.shownUnlock, Unlock.mine);
    expect(find.text('Mine unlocked!'), findsOneWidget);
    await tapKey(tester, 'unlock-go');
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);
    expect(game.overlays.isActive(MineView.id), isTrue);
    return game;
  }

  testWidgets('the mine opens from its unlock popup and Back closes it', (
    tester,
  ) async {
    final game = await openMine(tester);
    expect(textOf(tester, 'mine-status'), '1 miner  ·  0 idle');
    expect(plainTextOf(tester, 'miners-0'), '1');
    expect(textOf(tester, 'depth-locked'), startsWith('Depth 2'));
    await tapKey(tester, 'mine-back');
    expect(game.overlays.isActive(MineView.id), isFalse);
  });

  testWidgets('the miners dig while the player is in the battle', (
    tester,
  ) async {
    final game = await openMine(tester);
    await tapKey(tester, 'mine-back');
    // Frames are cut to a quarter of a second each.
    final frames = (Mine.secondsAt(0) / 0.25).ceil() + 4;
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(game.progress.mine.ores[Ore.copper], Mine.haulAt(0));
  });

  testWidgets('miners are moved with the buttons on each depth', (
    tester,
  ) async {
    final game = await openMine(tester);
    final mine = game.progress.mine;
    for (final ore in Ore.values) {
      mine.ores[ore] = 100000;
    }
    game.progress
      ..buyMining(MiningUpgrade.nextDepth)
      ..buyMining(MiningUpgrade.miners);
    await tester.pump(const Duration(milliseconds: 100));
    expect(plainTextOf(tester, 'miners-1'), '1');

    await tapKey(tester, 'miner-remove-1');
    expect(textOf(tester, 'mine-status'), '2 miners  ·  1 idle');
    await tapKey(tester, 'miner-add-0');
    expect(plainTextOf(tester, 'miners-0'), '2');
    expect(plainTextOf(tester, 'miners-1'), '0');
    await tapKey(tester, 'miner-all-1');
    expect(mine.minersAt(0), 0);
    expect(mine.minersAt(1), 2);
  });

  testWidgets('mine and hero upgrades are bought with ore', (tester) async {
    final game = await openMine(tester);
    final progress = game.progress;

    await tapKey(tester, 'tab-mine-upgrades');
    await tapKey(tester, 'buy-mining-miners');
    expect(progress.miningLevelOf(MiningUpgrade.miners), 0);
    final price = progress.miningCostOf(MiningUpgrade.miners)!.single;
    progress.mine.ores[price.ore!] = price.amount;
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'buy-mining-miners');
    expect(progress.miningLevelOf(MiningUpgrade.miners), 1);
    expect(progress.mine.minerCount, 2);

    await tapKey(tester, 'tab-mine-hero');
    final crit = progress.mineHeroCostOf(MineHeroUpgrade.criticalHits)!.single;
    progress.mine.ores[crit.ore!] = crit.amount;
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'buy-mine-hero-criticalHits');
    expect(progress.mineHeroLevelOf(MineHeroUpgrade.criticalHits), 1);
    expect(game.battle.critChance, greaterThan(0));
  });

  testWidgets('the resources button in the mine shows the ore', (tester) async {
    final game = await openMine(tester);
    game.progress.mine.ores[Ore.tin] = 7;
    await tapKey(tester, 'mine-resources');
    expect(game.overlays.isActive(ResourcesPopup.mineId), isTrue);
    expect(textOf(tester, 'ore-tin'), '7');
  });

  testWidgets('the welcome back popup shows the ore dug while away', (
    tester,
  ) async {
    final game = await openMine(tester);
    game.catchUp(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isTrue);
    expect(textOf(tester, 'offline-ore-copper'), startsWith('+'));
  });
}
