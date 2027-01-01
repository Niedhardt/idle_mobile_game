import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/components/game_button.dart';
import 'package:idle_mobile_game/game/components/pixel_art.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/unlock.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/ui/transmutationist_view.dart';
import 'package:idle_mobile_game/game/ui/popup.dart';
import 'package:idle_mobile_game/game/ui/resources_popup.dart';
import 'package:idle_mobile_game/game/ui/unlock_popup.dart';
import 'package:idle_mobile_game/game/ui/welcome_back_popup.dart';

void main() {
  final green = Balance.orbs[GameMaterial.greenGel]!;

  /// Gives the experience to reach the transmutationist's player level.
  void reachTransmutationist(IdleGame game) {
    for (var level = 1; level < Balance.transmutationistLevel; level++) {
      game.progress.experience += PlayerLevel.neededFor(level);
    }
  }

  /// A game where the transmutationist was just unlocked, and Go in the unlock
  /// popup opened it.
  Future<IdleGame> openTransmutationist(WidgetTester tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    reachTransmutationist(game);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isTrue);
    expect(game.shownUnlock, Unlock.transmutationist);
    await tester.tap(find.byKey(const ValueKey('unlock-go')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);
    expect(game.overlays.isActive(TransmutationistView.id), isTrue);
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
    reachTransmutationist(game);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('unlock-later')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);
    expect(game.overlays.isActive(TransmutationistView.id), isFalse);
    expect(game.shownUnlock, isNull);

    final button = game.world.children.whereType<GameButton>().singleWhere(
      (b) => b.art == flaskIconArt,
    );
    final screen = game.camera.localToGlobal(button.absoluteCenter);
    await tester.tapAt(Offset(screen.x, screen.y));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(TransmutationistView.id), isTrue);
  });

  testWidgets('an unlock while away shows after the welcome back popup', (
    tester,
  ) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.catchUp(const Duration(hours: 1));
    reachTransmutationist(game);
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isTrue);
    expect(game.overlays.isActive(UnlockPopup.id), isFalse);

    await tester.tap(find.byKey(const ValueKey('offline-collect')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isFalse);
    expect(game.overlays.isActive(UnlockPopup.id), isTrue);
  });

  test('unlocks open once, at their player level', () {
    expect(Unlock.between(1, Balance.transmutationistLevel - 1), isEmpty);
    expect(Unlock.between(1, Balance.transmutationistLevel), [
      Unlock.transmutationist,
    ]);
    expect(
      Unlock.between(Balance.transmutationistLevel, Balance.mineLevel - 1),
      isEmpty,
    );
    expect(Unlock.between(1, Balance.mineLevel), [
      Unlock.transmutationist,
      Unlock.mine,
    ]);
    expect(Unlock.between(Balance.mineLevel, 100), isEmpty);
  });

  testWidgets('the transmutationist transmutes the bar the player picks', (
    tester,
  ) async {
    final game = await openTransmutationist(tester);
    final transmuter = game.progress.transmuter;
    expect(textOf(tester, 'circle-status'), 'Pick an orb to make');

    game.progress.materials[GameMaterial.greenGel] = green.materials;
    await tapKey(tester, 'transmute-greenGel');
    expect(transmuter.selected, GameMaterial.greenGel);
    expect(transmuter.isTransmuting(0), isTrue);
    expect(textOf(tester, 'circle-status'), startsWith('Green gel orb'));

    // Tapping the circle helps a little.
    final before = transmuter.secondsLeft(0)!;
    await tapKey(tester, 'circle');
    expect(transmuter.secondsLeft(0)!, lessThan(before - 0.4));

    // Bars that are locked cannot be picked.
    await tapKey(tester, 'transmute-blueGel');
    expect(transmuter.selected, GameMaterial.greenGel);
  });

  testWidgets('transmuting keeps going in the battle', (tester) async {
    final game = await openTransmutationist(tester);
    game.progress.materials[GameMaterial.greenGel] = green.materials;
    await tapKey(tester, 'transmute-greenGel');
    await tapKey(tester, 'transmutationist-back');
    expect(game.overlays.isActive(TransmutationistView.id), isFalse);

    game.speed = 20;
    for (
      var i = 0;
      i < 200 && game.progress.transmuter.orbs[GameMaterial.greenGel] == 0;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(game.progress.transmuter.orbs[GameMaterial.greenGel], 1);
  });

  testWidgets('the resources popup in the transmutationist shows the orbs', (
    tester,
  ) async {
    final game = await openTransmutationist(tester);
    game.progress.transmuter.orbs[GameMaterial.greenGel] = 3;
    await tapKey(tester, 'transmutationist-resources');
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.overlays.isActive(ResourcesPopup.transmutationistId), isTrue);
    expect(textOf(tester, 'orb-greenGel'), '3');

    await tapKey(tester, '${ResourcesPopup.transmutationistId}-close');
    expect(game.overlays.isActive(ResourcesPopup.transmutationistId), isFalse);
    expect(game.overlays.isActive(TransmutationistView.id), isTrue);
  });

  testWidgets('the icon buttons switch between the views', (tester) async {
    await openTransmutationist(tester);
    expect(find.byKey(const ValueKey('transmute-greenGel')), findsOneWidget);
    await tapKey(tester, 'tab-upgrades');
    expect(find.byKey(const ValueKey('transmute-greenGel')), findsNothing);
    expect(find.text('Transmutationist upgrades'), findsOneWidget);
    await tapKey(tester, 'tab-hero');
    expect(find.text('Hero upgrades'), findsOneWidget);
    await tapKey(tester, 'tab-transmuting');
    expect(find.byKey(const ValueKey('transmute-greenGel')), findsOneWidget);
  });

  testWidgets('transmutationist upgrades are bought with materials and orbs', (
    tester,
  ) async {
    final game = await openTransmutationist(tester);
    final progress = game.progress;
    await tapKey(tester, 'tab-upgrades');

    // A disabled button does nothing.
    await tapKey(tester, 'buy-transmute-transmutingSpeed');
    expect(progress.transmuteLevelOf(TransmuteUpgrade.transmutingSpeed), 0);

    progress.materials[GameMaterial.greenGel] = 1000;
    progress.transmuter.orbs[GameMaterial.greenGel] = 100;
    await tester.pump(const Duration(milliseconds: 100));
    await tapKey(tester, 'buy-transmute-transmutingSpeed');
    expect(progress.transmuteLevelOf(TransmuteUpgrade.transmutingSpeed), 1);
    await tapKey(tester, 'buy-transmute-nextOrb');
    expect(progress.transmuter.isUnlocked(GameMaterial.blueGel), isTrue);

    // Blue orbs can now be made.
    await tapKey(tester, 'tab-transmuting');
    progress.materials[GameMaterial.blueGel] = 100;
    await tapKey(tester, 'transmute-blueGel');
    expect(progress.transmuter.selected, GameMaterial.blueGel);
  });

  testWidgets('hero upgrades make the battle stronger', (tester) async {
    final game = await openTransmutationist(tester);
    await tapKey(tester, 'tab-hero');
    game.progress.transmuter.orbs[GameMaterial.greenGel] = 100;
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
    expect(game.progress.transmuter.orbs[GameMaterial.greenGel], lessThan(100));
  });

  testWidgets('the battle resources popup has no orbs', (tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.overlays.add(ResourcesPopup.id);
    await tester.pump();
    expect(find.byKey(const ValueKey('material-greenGel')), findsOneWidget);
    expect(find.byKey(const ValueKey('orb-greenGel')), findsNothing);
  });
}
