import 'dart:convert';

import 'package:flame/components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/components/game_button.dart';
import 'package:idle_mobile_game/game/components/pixel_art.dart';
import 'package:idle_mobile_game/game/components/stage_background.dart';
import 'package:idle_mobile_game/game/components/monster_component.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/game_save.dart';
import 'package:idle_mobile_game/game/model/monster.dart';
import 'package:idle_mobile_game/game/model/level.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/save_store.dart';
import 'package:idle_mobile_game/game/ui/popup.dart';
import 'package:idle_mobile_game/game/ui/resources_popup.dart';
import 'package:idle_mobile_game/game/ui/stats_popup.dart';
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
      upgradesIconArt,
      blacksmithIconArt,
      flaskIconArt,
      circleIconArt,
      robedCatArt,
      robedCatBlinkArt,
      wizardHatArt,
      gelOrbArt,
      wingOrbArt,
      moreIconArt,
      padlockArt,
    ]) {
      expect(art.rows.map((row) => row.length).toSet(), {art.width});
    }
    // Blinking swaps one drawing for the other, so they must line up.
    expect(characterBlinkArt.width, characterArt.width);
    expect(characterBlinkArt.height, characterArt.height);
  });

  /// Taps a button drawn in the game.
  Future<void> tapButton(
    WidgetTester tester,
    IdleGame game,
    bool Function(GameButton) which,
  ) async {
    final button = game.world.children.whereType<GameButton>().singleWhere(
      which,
    );
    final screen = game.camera.localToGlobal(button.absoluteCenter);
    await tester.tapAt(Offset(screen.x, screen.y));
    // Lets the tap recognizers' timers run out.
    await tester.pump(const Duration(milliseconds: 100));
  }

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
    expect(game.world.children.whereType<MonsterComponent>(), hasLength(5));

    await pumpUntil(tester, () => battle.phase == BattlePhase.defeated);
    await pumpUntil(tester, () => battle.phase == BattlePhase.fighting);
    await tester.pump(const Duration(milliseconds: 50));
    expect(battle.level, 1);
    expect(game.world.children.whereType<MonsterComponent>(), hasLength(5));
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

    Future<void> openPopup() =>
        tapButton(tester, game, (b) => b.art == upgradesIconArt);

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

  testWidgets('the materials are shown in a popup from the top bar', (
    tester,
  ) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    game.progress.materials[GameMaterial.blueGel] = 42;

    await tapButton(tester, game, (b) => b.art == gelArt);
    expect(game.overlays.isActive(ResourcesPopup.id), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    final blue = find.byKey(const ValueKey('material-blueGel'));
    expect(tester.widget<FitText>(blue).text, '42');

    await tester.tap(find.byKey(const ValueKey('resources-close')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(ResourcesPopup.id), isFalse);
  });

  testWidgets('bat stages have a cave background', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    final background = game.world.children.whereType<StageBackground>().single;
    expect(background.kind(), MonsterKind.slime);
    game.battle.startRunAt(Level.stagesPerKind + 1);
    await tester.pump();
    expect(background.kind(), MonsterKind.bat);
  });

  testWidgets('tapping the player level shows the stats', (tester) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();

    final area = game.world.children.whereType<TapArea>().single;
    final screen = game.camera.localToGlobal(area.absoluteCenter);
    await tester.tapAt(Offset(screen.x, screen.y));
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.overlays.isActive(StatsPopup.id), isTrue);

    String shown(String key) =>
        tester.widget<FitText>(find.byKey(ValueKey('stat-$key'))).text;
    expect(shown('level'), 'Lv 1');
    expect(shown('damage'), formatStat(game.battle.damage));
    expect(shown('health'), formatStat(game.battle.maxHealth));
    expect(shown('targets'), '${game.battle.targets}');
    // The transmutationist's stats wait for it to unlock.
    expect(find.byKey(const ValueKey('stat-circles')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('stats-close')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(StatsPopup.id), isFalse);
  });

  test('stats are shown with one decimal when small', () {
    expect(formatStat(1.03), '1');
    expect(formatStat(1.25), '1.3');
    expect(formatStat(12), '12');
    expect(formatStat(12345), '12.3K');
    expect(formatPercent(0.15), '15%');
    expect(formatPercent(0.025), '2.5%');
    expect(formatMultiplier(1.12), 'x1.12');
  });

  testWidgets('the transmutationist and mine buttons unlock at their levels', (
    tester,
  ) async {
    final game = IdleGame();
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    GameButton button(PixelArt art) => game.world.children
        .whereType<GameButton>()
        .singleWhere((b) => b.art == art);
    final transmutationist = button(flaskIconArt);
    final mine = button(pickaxeIconArt);
    expect(transmutationist.lockText, 'Lv ${Balance.transmutationistLevel}');
    expect(mine.lockText, 'Lv ${Balance.mineLevel}');

    int neededFor(int playerLevel) => [
      for (var level = 1; level < playerLevel; level++)
        PlayerLevel.neededFor(level),
    ].fold(0, (sum, n) => sum + n);
    game.progress.experience = neededFor(Balance.transmutationistLevel);
    expect(transmutationist.lockText, isNull);
    expect(mine.lockText, isNotNull);
    game.progress.experience = neededFor(Balance.mineLevel);
    expect(mine.lockText, isNull);
  });

  testWidgets('the speed button makes the battle run faster', (tester) async {
    final game = IdleGame(testingTools: true);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    bool isSpeed(GameButton b) => b.label?.call().startsWith('x') ?? false;

    expect(game.speed, 1);
    await tapButton(tester, game, isSpeed);
    expect(game.speed, 5);
    await tapButton(tester, game, isSpeed);
    expect(game.speed, 20);
    await tapButton(tester, game, isSpeed);
    expect(game.speed, 1);

    // At x20, a few seconds clear several stages.
    game.speed = 20;
    await pumpUntil(tester, () => game.battle.level >= 3, frames: 100);
  });

  testWidgets('release builds have no speed button', (tester) async {
    final game = IdleGame(testingTools: false);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    final labels = game.world.children.whereType<GameButton>().map(
      (b) => b.label?.call(),
    );
    expect(labels, isNot(contains('x1')));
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

    final slime = game.world.children.whereType<MonsterComponent>().single;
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
