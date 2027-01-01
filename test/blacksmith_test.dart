import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/components/game_button.dart';
import 'package:idle_mobile_game/game/components/pixel_art.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/model/unlock.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/ui/blacksmith_view.dart';
import 'package:idle_mobile_game/game/ui/popup.dart';
import 'package:idle_mobile_game/game/ui/resources_popup.dart';
import 'package:idle_mobile_game/game/ui/unlock_popup.dart';
import 'package:idle_mobile_game/game/ui/welcome_back_popup.dart';

void main() {
  final green = Balance.bars[SlimeColor.green]!;

  /// Gives the experience to reach the blacksmith's player level.
  void reachBlacksmith(IdleGame game) {
    for (var level = 1; level < Balance.blacksmithLevel; level++) {
      game.progress.experience += PlayerLevel.neededFor(level);
    }
  }

  /// A game where the blacksmith was just unlocked, and Go in the unlock
  /// popup opened it.
  Future<IdleGame> openBlacksmith(WidgetTester tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    reachBlacksmith(game);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isTrue);
    expect(game.shownUnlock, Unlock.blacksmith);
    await tester.tap(find.byKey(const ValueKey('unlock-go')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);
    expect(game.overlays.isActive(BlacksmithView.id), isTrue);
    return game;
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump(const Duration(milliseconds: 100));
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<FitText>(find.byKey(ValueKey(key))).text;

  testWidgets('Later closes the unlock popup, and the button opens it', (
    tester,
  ) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    reachBlacksmith(game);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('unlock-later')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);
    expect(game.overlays.isActive(BlacksmithView.id), isFalse);
    expect(game.shownUnlock, isNull);

    final button = game.world.children.whereType<GameButton>().singleWhere(
      (b) => b.art == blacksmithIconArt,
    );
    final screen = game.camera.localToGlobal(button.absoluteCenter);
    await tester.tapAt(Offset(screen.x, screen.y));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(BlacksmithView.id), isTrue);
  });

  testWidgets('an unlock while away shows after the welcome back popup', (
    tester,
  ) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.catchUp(const Duration(hours: 1));
    reachBlacksmith(game);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isTrue);
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);

    await tester.tap(find.byKey(const ValueKey('offline-collect')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isFalse);
    expect(game.overlays.isActive(UnlockPopup.id), isTrue);
  });

  test('unlocks open once, at their player level', () {
    expect(Unlock.between(1, Balance.blacksmithLevel - 1), isEmpty);
    expect(Unlock.between(1, Balance.blacksmithLevel), [Unlock.blacksmith]);
    expect(Unlock.between(Balance.blacksmithLevel, 20), isEmpty);
  });

  testWidgets('the blacksmith smelts the bar the player picks', (tester) async {
    final game = await openBlacksmith(tester);
    final smelter = game.progress.smelter;
    expect(textOf(tester, 'furnace-status'), 'Pick a bar to smelt');

    game.progress.materials[GameMaterial.greenGel] =
        green.materials[GameMaterial.greenGel]!;
    await tapKey(tester, 'smelt-green');
    expect(smelter.selected, SlimeColor.green);
    expect(smelter.isSmelting(0), isTrue);
    expect(textOf(tester, 'furnace-status'), startsWith('Green bar'));

    // Tapping the furnace helps a little.
    final before = smelter.secondsLeft(0)!;
    await tapKey(tester, 'furnace');
    expect(smelter.secondsLeft(0)!, lessThan(before - 0.4));

    // Bars that are locked cannot be picked.
    await tapKey(tester, 'smelt-blue');
    expect(smelter.selected, SlimeColor.green);
  });

  testWidgets('smelting keeps going in the battle', (tester) async {
    final game = await openBlacksmith(tester);
    game.progress.materials[GameMaterial.greenGel] =
        green.materials[GameMaterial.greenGel]!;
    await tapKey(tester, 'smelt-green');
    await tapKey(tester, 'blacksmith-back');
    expect(game.overlays.isActive(BlacksmithView.id), isFalse);

    game.speed = 20;
    for (
      var i = 0;
      i < 200 && game.progress.smelter.bars[SlimeColor.green] == 0;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(game.progress.smelter.bars[SlimeColor.green], 1);
  });

  testWidgets('the resources popup in the blacksmith shows the bars', (
    tester,
  ) async {
    final game = await openBlacksmith(tester);
    game.progress.smelter.bars[SlimeColor.green] = 3;
    await tapKey(tester, 'blacksmith-resources');
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.overlays.isActive(ResourcesPopup.blacksmithId), isTrue);
    expect(textOf(tester, 'bar-green'), '3');

    await tapKey(tester, '${ResourcesPopup.blacksmithId}-close');
    expect(game.overlays.isActive(ResourcesPopup.blacksmithId), isFalse);
    expect(game.overlays.isActive(BlacksmithView.id), isTrue);
  });

  testWidgets('the icon buttons switch between the views', (tester) async {
    await openBlacksmith(tester);
    expect(find.byKey(const ValueKey('smelt-green')), findsOneWidget);
    await tapKey(tester, 'tab-blacksmith');
    expect(find.byKey(const ValueKey('smelt-green')), findsNothing);
    expect(find.text('Blacksmith upgrades'), findsOneWidget);
    await tapKey(tester, 'tab-hero');
    expect(find.text('Hero upgrades'), findsOneWidget);
    await tapKey(tester, 'tab-smelting');
    expect(find.byKey(const ValueKey('smelt-green')), findsOneWidget);
  });

  testWidgets('blacksmith upgrades are bought with gel and bars', (
    tester,
  ) async {
    final game = await openBlacksmith(tester);
    final progress = game.progress;
    await tapKey(tester, 'tab-blacksmith');

    // A disabled button does nothing.
    await tapKey(tester, 'buy-blacksmith-smeltingSpeed');
    expect(progress.blacksmithLevelOf(BlacksmithUpgrade.smeltingSpeed), 0);

    progress.materials[GameMaterial.greenGel] = 1000;
    progress.smelter.bars[SlimeColor.green] = 100;
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'buy-blacksmith-smeltingSpeed');
    expect(progress.blacksmithLevelOf(BlacksmithUpgrade.smeltingSpeed), 1);
    await tapKey(tester, 'buy-blacksmith-nextBar');
    expect(progress.smelter.isUnlocked(SlimeColor.blue), isTrue);

    // Blue bars can now be smelted.
    await tapKey(tester, 'tab-smelting');
    progress.materials[GameMaterial.blueGel] = 100;
    await tapKey(tester, 'smelt-blue');
    expect(progress.smelter.selected, SlimeColor.blue);
  });

  testWidgets('hero upgrades make the battle stronger', (tester) async {
    final game = await openBlacksmith(tester);
    await tapKey(tester, 'tab-hero');
    game.progress.smelter.bars[SlimeColor.green] = 100;
    await tester.pump(const Duration(milliseconds: 100));
    final damage = game.battle.damage;
    final health = game.battle.maxHealth;

    await tapKey(tester, 'buy-hero-damage');
    await tapKey(tester, 'buy-hero-health');
    await tapKey(tester, 'buy-hero-fingerDamage');
    final damageStep = Balance.heroUpgradeSteps[HeroUpgrade.damage]!;
    final healthStep = Balance.heroUpgradeSteps[HeroUpgrade.health]!;
    expect(game.battle.damage, closeTo(damage * (1 + damageStep), 1e-9));
    expect(game.battle.maxHealth, closeTo(health * (1 + healthStep), 1e-9));
    expect(
      game.battle.fingerShare,
      Balance.fingerDamageShare +
          Balance.heroUpgradeSteps[HeroUpgrade.fingerDamage]!,
    );
    expect(game.progress.smelter.bars[SlimeColor.green], lessThan(100));
  });

  testWidgets('the battle resources popup has no bars', (tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.overlays.add(ResourcesPopup.id);
    await tester.pump();
    expect(find.byKey(const ValueKey('material-greenGel')), findsOneWidget);
    expect(find.byKey(const ValueKey('bar-green')), findsNothing);
  });
}
