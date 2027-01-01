import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/format.dart';
import 'package:idle_mobile_game/game/idle_game.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/battle.dart';
import 'package:idle_mobile_game/game/model/game_save.dart';
import 'package:idle_mobile_game/game/model/offline.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/ui/popup.dart';
import 'package:idle_mobile_game/game/ui/welcome_back_popup.dart';

void main() {
  /// A new player's battle, ready to be played offline.
  (Progress, Battle) newGame() {
    final progress = Progress();
    final battle = Battle();
    progress.applyTo(battle);
    return (progress, battle);
  }

  OfflineReport? away(Progress progress, Battle battle, Duration time) =>
      playOffline(
        progress: progress,
        battle: battle,
        away: time,
        random: Random(1),
      );

  test('less than a minute away counts as nothing', () {
    final (progress, battle) = newGame();
    expect(away(progress, battle, const Duration(seconds: 59)), isNull);
    expect(away(progress, battle, const Duration(hours: -3)), isNull);
    expect(progress.kills, 0);
  });

  test(
    'time away earns gold, materials and experience, and moves up stages',
    () {
      final (progress, battle) = newGame();
      final report = away(progress, battle, const Duration(hours: 2))!;
      expect(report.away, const Duration(hours: 2));
      expect(report.capped, isFalse);
      expect(report.gold, greaterThan(0));
      expect(report.gold, progress.gold);
      expect(report.materials[GameMaterial.greenGel], greaterThan(0));
      expect(report.experience, progress.experience);
      expect(report.stageBefore, 1);
      expect(report.stageAfter, greaterThan(1));
      expect(battle.level, report.stageAfter);
      expect(battle.auto, isTrue);
    },
  );

  test('time away counts at half speed', () {
    final (progress, battle) = newGame();
    away(progress, battle, const Duration(minutes: 20));

    // The same battle played for half the time, with the app open.
    final (played, live) = newGame();
    final random = Random(1);
    live
      ..auto = true
      ..onEnemyKilled = ((enemy) => played.collectDrops(enemy.monster, random))
      ..update(const Duration(minutes: 10).inSeconds.toDouble());
    expect(progress.experience, played.experience);
    expect(progress.kills, played.kills);
  });

  test('at most 24 hours count, and long absences still add up', () {
    final (progress, battle) = newGame();
    final report = away(progress, battle, const Duration(hours: 50))!;
    expect(report.away, Balance.offlineMaxAway);
    expect(report.capped, isTrue);

    final (short, shortBattle) = newGame();
    final hour = away(short, shortBattle, const Duration(hours: 2))!;
    expect(report.experience, greaterThan(hour.experience * 5));
  });

  test('the circles transmute at half speed while away', () {
    final (progress, battle) = newGame();
    progress.materials[GameMaterial.greenGel] = 1000;
    progress.transmuter.select(SlimeColor.green);
    final report = away(progress, battle, const Duration(hours: 2))!;
    // 1 hour of transmuting.
    final bars = (3600 / Balance.bars[SlimeColor.green]!.seconds).floor();
    expect(report.bars[SlimeColor.green], bars);
    expect(progress.transmuter.bars[SlimeColor.green], bars);
  });

  test('the hero ends on the highest stage it cleared, with full health', () {
    final (progress, battle) = newGame();
    // The same battle played with the app open, at half the time.
    final (played, copy) = newGame();
    var cleared = 0;
    final random = Random(1);
    copy
      ..auto = true
      ..onEnemyKilled = ((enemy) => played.collectDrops(enemy.monster, random))
      ..onLevelCleared = ((level) => cleared = max(cleared, level))
      ..update(const Duration(minutes: 30).inSeconds.toDouble());

    final report = away(progress, battle, const Duration(hours: 1))!;
    expect(cleared, greaterThan(1));
    expect(report.stageAfter, cleared);
    expect(battle.level, cleared);
    expect(battle.highestLevel, cleared);
    expect(battle.health, battle.maxHealth);
  });

  test('with Auto off, the hero stays on the chosen stage', () {
    final (progress, battle) = newGame();
    battle.auto = false;
    final report = away(progress, battle, const Duration(hours: 1))!;
    expect(report.stageAfter, 1);
    expect(battle.level, 1);
    expect(battle.auto, isFalse);
    expect(battle.canGoUp, isTrue);
    expect(report.materials[GameMaterial.greenGel], greaterThan(0));
    for (final material in GameMaterial.values.skip(1)) {
      expect(report.materials[material], 0);
    }
  });

  test('a hero too weak for its stage ends on a stage it can clear', () {
    final (progress, battle) = newGame();
    battle.restoreRun(level: 12, highestLevel: 12, health: 20, auto: false);
    final report = away(progress, battle, const Duration(minutes: 20))!;
    expect(report.stageAfter, lessThan(12));
    expect(battle.auto, isTrue);
  });

  test('the time of a save is kept, and old saves have none', () {
    final at = DateTime.utc(2027, 1, 1, 12);
    final save = GameSave(
      progress: Progress(),
      level: 1,
      highestLevel: 1,
      health: 20,
      auto: true,
      savedAt: at,
    );
    expect(GameSave.fromJson(save.toJson())!.savedAt, at);
    final old = GameSave.fromJson({
      'version': 4,
      'progress': <String, dynamic>{},
      'run': {'level': 1, 'highestLevel': 1, 'health': 20, 'auto': true},
    })!;
    expect(old.savedAt, isNull);
  });

  test('durations are hours and minutes', () {
    expect(formatDuration(const Duration(minutes: 45)), '45m');
    expect(formatDuration(const Duration(hours: 2)), '2h');
    expect(formatDuration(const Duration(hours: 3, minutes: 12)), '3h 12m');
    expect(formatDuration(const Duration(hours: 24)), '24h');
  });

  testWidgets('starting after time away shows what was earned', (tester) async {
    final now = DateTime.utc(2027, 1, 1, 12);
    final game = IdleGame(
      testingTools: false,
      clock: () => now,
      save: GameSave(
        progress: Progress(),
        level: 1,
        highestLevel: 1,
        health: 20,
        auto: true,
        savedAt: now.subtract(const Duration(hours: 3)),
      ),
    );
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    expect(game.overlays.isActive(WelcomeBackPopup.id), isTrue);
    expect(
      tester.widget<FitText>(find.byKey(const ValueKey('offline-away'))).text,
      '3h',
    );
    expect(game.progress.gold, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('offline-collect')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isFalse);
  });

  testWidgets('a long gap between frames counts as time away', (tester) async {
    var now = DateTime.utc(2027, 1, 1, 12);
    final game = IdleGame(testingTools: false, clock: () => now);
    await tester.pumpWidget(IdleGame.widgetFor(game));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isFalse);

    now = now.add(const Duration(minutes: 30));
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.overlays.isActive(WelcomeBackPopup.id), isTrue);
    expect(game.offlineReport!.away, const Duration(minutes: 30));
  });
}
