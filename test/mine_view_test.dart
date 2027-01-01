import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/mine.dart';
import 'package:idle_mobile_game/game/model/ore.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/unlock.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/components/game_button.dart';
import 'package:idle_mobile_game/game/model/forge.dart';
import 'package:idle_mobile_game/game/ui/blacksmith_view.dart';
import 'package:idle_mobile_game/game/ui/mine_banner.dart';
import 'package:idle_mobile_game/game/ui/mine_event_panel.dart';
import 'package:idle_mobile_game/game/ui/mine_view.dart';
import 'package:idle_mobile_game/game/ui/testing_popup.dart';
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
  Future<IdleGame> openMine(
    WidgetTester tester, {
    bool testingTools = false,
  }) async {
    final game = IdleGame(testingTools: testingTools);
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

  /// Taps [spot] in the area drawn by [key], which is [size] big before it is
  /// scaled to the screen.
  Future<void> tapAt(
    WidgetTester tester,
    String key,
    Size size,
    Offset spot,
  ) async {
    final rect = tester.getRect(find.byKey(ValueKey(key)));
    final scale = rect.width / size.width;
    await tester.tapAt(rect.topLeft + spot * scale);
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('an event shows a banner in the battle that opens the mine', (
    tester,
  ) async {
    final game = await openMine(tester);
    await tapKey(tester, 'mine-back');
    game.progress.mine.startEvent(MineEvent.gemCave);
    // Long enough for the banner to slide in.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(game.overlays.isActive(MineBanner.id), isTrue);
    expect(find.text(mineEventNews[MineEvent.gemCave]!), findsOneWidget);

    await tapKey(tester, 'mine-banner');
    expect(game.overlays.isActive(MineBanner.id), isFalse);
    expect(game.overlays.isActive(MineView.id), isTrue);
    expect(find.byKey(const ValueKey('event-0')), findsOneWidget);
  });

  testWidgets('the banner goes away by itself, and the event waits', (
    tester,
  ) async {
    final game = await openMine(tester);
    await tapKey(tester, 'mine-back');
    game.progress.mine.startEvent(MineEvent.friendlyMole);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(MineBanner.id), isTrue);
    await tester.pump(const Duration(seconds: MineBanner.seconds + 1));
    expect(game.overlays.isActive(MineBanner.id), isFalse);
    expect(game.progress.mine.events, [MineEvent.friendlyMole]);
  });

  testWidgets('no banner shows while the player is in the mine', (
    tester,
  ) async {
    final game = await openMine(tester);
    game.progress.mine.startEvent(MineEvent.treasureCart);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(MineBanner.id), isFalse);
    expect(find.byKey(const ValueKey('event-0')), findsOneWidget);
  });

  testWidgets('tapping every gem in a gem cave gives ore', (tester) async {
    final game = await openMine(tester);
    final mine = game.progress.mine;
    mine.startEvent(MineEvent.gemCave);
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'event-0');
    expect(textOf(tester, 'event-text'), 'Tap every gem');

    // Closing before the end keeps the event.
    await tapKey(tester, '${MineEventPanel.id}-close');
    expect(mine.events, [MineEvent.gemCave]);
    await tapKey(tester, 'event-0');

    final before = mine.ores[Ore.copper]!;
    for (final gem in MineEventPanel.gemSpots) {
      await tapAt(tester, 'event-area', MineEventPanel.areaSize, gem);
    }
    final amount = Balance.gems * Balance.gemHauls * Mine.haulAt(0);
    // The miner may have dug a little meanwhile.
    expect(mine.ores[Ore.copper]! - before, greaterThanOrEqualTo(amount));
    expect(mine.events, isEmpty);
    expect(textOf(tester, 'event-text'), '+$amount Copper ore');
    await tapKey(tester, 'event-collect');
    expect(find.byKey(const ValueKey('event-area')), findsNothing);
    expect(find.byKey(const ValueKey('event-0')), findsNothing);
  });

  testWidgets('the lost kitten is found by its eyes, and then digs', (
    tester,
  ) async {
    final game = await openMine(tester);
    final mine = game.progress.mine;
    mine.startEvent(MineEvent.lostKitten);
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'event-0');
    // Wrong eyes are bats that fly off, so tapping every pair finds it.
    for (final eyes in MineEventPanel.eyeSpots) {
      await tapAt(tester, 'event-area', MineEventPanel.areaSize, eyes);
    }
    expect(mine.kittenSeconds, greaterThan(0));
    expect(textOf(tester, 'event-text'), startsWith('The kitten digs'));
    await tapKey(tester, 'event-collect');
    expect(textOf(tester, 'mine-helpers'), startsWith('Kitten digging'));
  });

  testWidgets('the treasure cart and the mole give their rewards', (
    tester,
  ) async {
    final game = await openMine(tester);
    final progress = game.progress;
    progress.mine
      ..startEvent(MineEvent.treasureCart)
      ..startEvent(MineEvent.friendlyMole);
    await tester.pump(const Duration(milliseconds: 100));

    await tapKey(tester, 'event-0');
    await tapAt(
      tester,
      'event-area',
      MineEventPanel.areaSize,
      MineEventPanel.cartCenter,
    );
    expect(textOf(tester, 'event-text'), startsWith('+'));
    await tapKey(tester, 'event-collect');

    await tapKey(tester, 'event-0');
    await tapAt(
      tester,
      'event-area',
      MineEventPanel.areaSize,
      MineEventPanel.moleCenter,
    );
    expect(progress.mine.moleSeconds, greaterThan(0));
    await tapKey(tester, 'event-collect');
    expect(progress.mine.events, isEmpty);
    expect(textOf(tester, 'mine-helpers'), startsWith('Mole: x2'));
  });

  testWidgets('tapping a rich vein breaks it for ore', (tester) async {
    final game = await openMine(tester);
    final mine = game.progress.mine..startVein();
    await tester.pump(const Duration(milliseconds: 100));
    final spot = MineView.veinSpots[mine.vein!.spot];
    final before = mine.ores[Ore.copper]!;
    for (var i = 0; i < Balance.veinTaps; i++) {
      await tapAt(tester, 'mine-scene', const Size(360, 230), spot);
    }
    expect(mine.vein, isNull);
    expect(
      mine.ores[Ore.copper]! - before,
      greaterThanOrEqualTo(Balance.veinHauls * Mine.haulAt(0)),
    );
  });

  testWidgets('the testing tools start events and veins at once', (
    tester,
  ) async {
    final game = await openMine(tester, testingTools: true);
    expect(
      game.world.children.whereType<GameButton>().where(
        (b) => b.label?.call() == 'Ev',
      ),
      hasLength(1),
    );
    await tapKey(tester, 'mine-back');
    game.overlays.add(TestingPopup.id);
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'testing-lostKitten');
    expect(game.progress.mine.events, [MineEvent.lostKitten]);
    expect(game.overlays.isActive(MineBanner.id), isTrue);

    game.overlays.add(TestingPopup.id);
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'testing-vein');
    expect(game.overlays.isActive(MineView.id), isTrue);
    expect(game.progress.mine.vein, isNotNull);
  });

  testWidgets('the blacksmith opens from the mine, smelts and sells upgrades', (
    tester,
  ) async {
    final game = await openMine(tester);
    final progress = game.progress;
    await tapKey(tester, 'mine-blacksmith');
    expect(game.overlays.isActive(BlacksmithView.id), isTrue);
    expect(textOf(tester, 'forge-status'), 'Pick a bar to make');
    expect(
      tester
          .widget<PixelButton>(find.byKey(const ValueKey('smelt-copper')))
          .label,
      'Smelt',
    );
    expect(
      tester.widget<PixelButton>(find.byKey(const ValueKey('smelt-tin'))).label,
      'Locked',
    );

    final copper = Balance.bars[Ore.copper]!;
    progress.mine.ores[Ore.copper] = copper.ore;
    progress.transmuter.orbs[Forge.orbFor(Ore.copper)] = 1;
    await tapKey(tester, 'smelt-copper');
    expect(progress.forge.selected, Ore.copper);
    expect(find.text('Stop'), findsOneWidget);
    expect(progress.mine.ores[Ore.copper], 0);

    // Tapping the forge helps, and the bar is done in time.
    await tapKey(tester, 'forge');
    expect(progress.forge.fractionOf(0), greaterThan(0));
    // The game moves the forge on while the mine is open.
    for (var i = 0; i < copper.seconds * 10; i++) {
      game.update(0.1);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(progress.forge.bars[Ore.copper], 1);
    expect(textOf(tester, 'forge-status'), startsWith('Waiting'));

    progress.forge.bars[Ore.copper] = 1000;
    await tapKey(tester, 'tab-tools');
    await tapKey(tester, 'buy-smithing-pickaxe');
    expect(progress.smithingLevelOf(SmithingUpgrade.pickaxe), 1);
    await tapKey(tester, 'tab-gear');
    await tapKey(tester, 'buy-smithing-weapon');
    expect(progress.smithingLevelOf(SmithingUpgrade.weapon), 1);

    await tapKey(tester, 'blacksmith-back');
    expect(game.overlays.isActive(BlacksmithView.id), isFalse);
    expect(game.overlays.isActive(MineView.id), isTrue);
  });

  testWidgets('the next depth of a new ore asks for a lantern', (tester) async {
    final game = await openMine(tester);
    final progress = game.progress;
    progress.mine.ores[Ore.copper] = 1000000;
    for (var i = 1; i < Balance.depthsPerOre; i++) {
      progress.buyMining(MiningUpgrade.nextDepth);
    }
    await tapKey(tester, 'tab-mine-upgrades');
    expect(find.textContaining('needs a copper lantern'), findsOneWidget);
    await tapKey(tester, 'buy-mining-nextDepth');
    expect(progress.unlockedDepths, Balance.depthsPerOre);
  });
}
