import 'dart:convert';

import 'package:flame/components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/components/game_button.dart';
import 'package:idle_mobile_game/game/components/pixel_art.dart';
import 'package:idle_mobile_game/game/components/slime_component.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/game_save.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/save_store.dart';
import 'package:idle_mobile_game/game/ui/upgrades_popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pixel art rows all have the same width', () {
    for (final art in [
      slimeArt,
      characterArt,
      characterBlinkArt,
      swordArt,
      coinArt,
      gelArt,
    ]) {
      expect(art.rows.map((row) => row.length).toSet(), {art.width});
    }
    // Blinking swaps one drawing for the other, so they must line up.
    expect(characterBlinkArt.width, characterArt.width);
    expect(characterBlinkArt.height, characterArt.height);
  });

  Future<void> pumpUntil(
    WidgetTester tester,
    bool Function() done, {
    int frames = 2000,
  }) async {
    for (var i = 0; i < frames && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done(), isTrue);
  }

  testWidgets('the game draws every enemy and survives a defeat', (
    tester,
  ) async {
    final progress = Progress.fromJson({
      'upgrades': {'maxEnemies': 4, 'targets': 4},
    });
    final game = IdleGame(
      save: GameSave(
        progress: progress,
        level: 1,
        highestLevel: 1,
        health: 20,
        auto: true,
      ),
    );
    final battle = game.battle;
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();

    await pumpUntil(tester, () => battle.phase == BattlePhase.fighting);
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.world.children.whereType<SlimeComponent>(), hasLength(5));

    await pumpUntil(tester, () => battle.phase == BattlePhase.defeated);
    await pumpUntil(tester, () => battle.phase == BattlePhase.fighting);
    await tester.pump(const Duration(milliseconds: 50));
    expect(battle.level, 1);
    expect(game.world.children.whereType<SlimeComponent>(), hasLength(5));
    expect(progress.kills, greaterThan(0));
  });

  testWidgets('upgrades are bought in a popup, and change the battle', (
    tester,
  ) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.progress.gold = 1000;

    // Lets the tap recognizers' timers run out.
    Future<void> settle() => tester.pump(const Duration(milliseconds: 100));

    Future<void> openPopup() async {
      final button = game.world.children.whereType<GameButton>().singleWhere(
        (b) => b.label?.call() == 'Upgrades',
      );
      final screen = game.camera.localToGlobal(button.absoluteCenter);
      await tester.tapAt(Offset(screen.x, screen.y));
      await settle();
    }

    Future<void> tapKey(String key) async {
      await tester.tap(find.byKey(ValueKey(key)));
      await settle();
    }

    expect(find.byKey(const ValueKey('buy-health')), findsNothing);
    await openPopup();
    expect(game.overlays.isActive(UpgradesPopup.id), isTrue);

    await tapKey('buy-health');
    expect(game.progress.levelOf(Upgrade.health), 1);
    expect(game.battle.maxHealth, game.progress.valueOf(Upgrade.health));
    expect(game.battle.health, game.battle.maxHealth);

    await tapKey('buy-targets');
    await tapKey('buy-maxEnemies');
    expect(game.battle.targets, 2);
    expect(game.battle.enemyCount, 2, reason: 'follows the suggestion');
    expect(game.progress.gold, lessThan(1000));

    await tapKey('upgrades-close');
    expect(game.overlays.isActive(UpgradesPopup.id), isFalse);

    // Tapping outside the popup also closes it.
    await openPopup();
    await tester.tapAt(const Offset(5, 5));
    await settle();
    expect(game.overlays.isActive(UpgradesPopup.id), isFalse);
  });

  testWidgets('a disabled buy button does nothing', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.overlays.add(UpgradesPopup.id);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('buy-damage')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.progress.levelOf(Upgrade.damage), 0);
  });

  testWidgets('holding a finger on an enemy damages it', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await pumpUntil(tester, () => game.battle.phase == BattlePhase.fighting);
    await tester.pump(const Duration(milliseconds: 50));

    final slime = game.world.children.whereType<SlimeComponent>().single;
    final target = game.camera.localToGlobal(
      slime.position - Vector2(0, slime.height / 2),
    );
    final gesture = await tester.startGesture(Offset(target.x, target.y));
    // Before the character's first strike, so only the finger has hit.
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump();
    expect(
      slime.enemy.health,
      slime.enemy.maxHealth - game.battle.fingerDamage,
    );
  });

  testWidgets('the game saves, and continues from the save', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = SaveStore(preferences);

    final first = IdleGame(store: store);
    await tester.pumpWidget(IdleGame.widgetFor(first));
    await pumpUntil(tester, () => first.battle.level >= 4);
    first.lifecycleStateChange(AppLifecycleState.paused);
    await tester.pump();
    final saved = jsonDecode(preferences.getString('save')!) as Map;
    expect((saved['run'] as Map)['level'], first.battle.level);

    final second = IdleGame(save: SaveStore(preferences).load(), store: store);
    await tester.pumpWidget(IdleGame.widgetFor(second));
    await tester.pump();
    expect(second.battle.level, first.battle.level);
    expect(second.progress.kills, first.progress.kills);
    expect(second.progress.gold, first.progress.gold);
  });
}
