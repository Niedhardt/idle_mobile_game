import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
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
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pixel art rows all have the same width', () {
    for (final art in [slimeArt, characterArt, swordArt, coinArt, gelArt]) {
      expect(art.rows.map((row) => row.length).toSet(), {art.width});
    }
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
      'upgrades': {'maxEnemies': 4},
      'enemyCount': 5,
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
    await tester.pumpWidget(GameWidget(game: game));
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

  testWidgets('buying an upgrade changes the battle', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(GameWidget(game: game));
    await tester.pump();
    game.progress.gold = 1000;

    Future<void> tapButton(GameButton button) async {
      final center = button.absoluteCenter;
      final screen = game.camera.localToGlobal(center);
      await tester.tapAt(Offset(screen.x, screen.y));
      // Lets the tap recognizer's timer run out.
      await tester.pump(const Duration(milliseconds: 100));
    }

    // The upgrade buttons are in the order of the upgrades.
    final buyButtons = game.world.children
        .expand((c) => c.children)
        .whereType<GameButton>()
        .toList();
    expect(buyButtons, hasLength(Upgrade.values.length));

    await tapButton(buyButtons[Upgrade.health.index]);
    expect(game.progress.levelOf(Upgrade.health), 1);
    expect(game.battle.maxHealth, game.progress.valueOf(Upgrade.health));
    expect(game.battle.health, game.battle.maxHealth);

    await tapButton(buyButtons[Upgrade.targets.index]);
    await tapButton(buyButtons[Upgrade.maxEnemies.index]);
    expect(game.battle.targets, 2);
    expect(game.progress.enemyCount, 2, reason: 'follows the suggestion');
    expect(game.battle.enemyCount, 2);
    expect(game.progress.gold, lessThan(1000));
  });

  testWidgets('holding a finger on an enemy damages it', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(GameWidget(game: game));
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
    await tester.pumpWidget(GameWidget(game: first));
    await pumpUntil(tester, () => first.battle.level >= 4);
    first.lifecycleStateChange(AppLifecycleState.paused);
    await tester.pump();
    final saved = jsonDecode(preferences.getString('save')!) as Map;
    expect((saved['run'] as Map)['level'], first.battle.level);

    final second = IdleGame(save: SaveStore(preferences).load(), store: store);
    await tester.pumpWidget(GameWidget(game: second));
    await tester.pump();
    expect(second.battle.level, first.battle.level);
    expect(second.progress.kills, first.progress.kills);
    expect(second.progress.gold, first.progress.gold);
  });
}
