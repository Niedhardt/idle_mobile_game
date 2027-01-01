import 'dart:math';

import '../balance.dart';
import 'battle.dart';
import 'game_material.dart';
import 'ore.dart';
import 'progress.dart';

/// What the game earned while it was closed.
class OfflineReport {
  OfflineReport({
    required this.away,
    required this.capped,
    required this.gold,
    required this.materials,
    required this.orbs,
    required this.ores,
    required this.bars,
    this.mineEvents = 0,
    required this.experience,
    required this.stageBefore,
    required this.stageAfter,
    required this.levelBefore,
    required this.levelAfter,
  });

  /// The time away that counted.
  final Duration away;

  /// Whether the player was away longer than counts.
  final bool capped;

  final int gold;

  /// Materials earned in the battle. The circles may have used some.
  final Map<GameMaterial, int> materials;
  final Map<GameMaterial, int> orbs;
  final Map<Ore, int> ores;
  final Map<Ore, int> bars;

  /// Events waiting in the mine when the player came back.
  final int mineEvents;
  final int experience;
  final int stageBefore;
  final int stageAfter;
  final int levelBefore;
  final int levelAfter;
}

/// Plays the time away at [Balance.offlineSpeed]: the battle with no finger,
/// the circles, the mine and the forges. Adds what was earned to [progress] and starts a new run
/// in [battle]. With Auto on, the hero moves up and ends on the highest stage
/// that was cleared. With Auto off, it stays on the chosen stage, unless it
/// was defeated there. Returns null when the time away is too short to count.
OfflineReport? playOffline({
  required Progress progress,
  required Battle battle,
  required Duration away,
  required Random random,
}) {
  if (away < Balance.offlineMinAway) {
    return null;
  }
  final counted = away > Balance.offlineMaxAway ? Balance.offlineMaxAway : away;
  final seconds = counted.inMilliseconds / 1000 * Balance.offlineSpeed;

  final gold = progress.gold;
  final materials = Map.of(progress.materials);
  final orbs = Map.of(progress.transmuter.orbs);
  final ores = Map.of(progress.mine.ores);
  final bars = Map.of(progress.forge.bars);
  final experience = progress.experience;
  final levelBefore = progress.playerLevel.level;
  final stageBefore = battle.level;
  final autoBefore = battle.auto;

  // A copy of the battle, so the screen does not follow every wave.
  final offline = Battle();
  progress.applyTo(offline);
  offline
    ..restoreRun(
      level: battle.level,
      highestLevel: battle.highestLevel,
      health: battle.health,
      auto: autoBefore,
    )
    ..onEnemyKilled = (enemy) => progress.collectDrops(enemy.monster, random);
  // A defeat starts over on stage 1 with Auto on, as when playing.
  var defeated = false;
  offline.onDefeat = () => defeated = true;
  // The hero ends on the highest stage it cleared, where it is strong enough
  // to stay, rather than where a run happened to end.
  var cleared = 0;
  offline.onLevelCleared = (level) => cleared = max(cleared, level);

  // Long absences play the first part in full, then use the earnings per
  // second of its last part for the rest. That keeps starting the app fast.
  final played = min(seconds, Balance.offlinePlayedSeconds);
  final window = seconds > played
      ? min(Balance.offlineRateWindow, played)
      : 0.0;
  offline.update(played - window);
  final goldMark = progress.gold;
  final materialMarks = Map.of(progress.materials);
  final experienceMark = progress.experience;
  offline.update(window);
  if (window > 0) {
    final scale = (seconds - played) / window;
    progress
      ..gold += ((progress.gold - goldMark) * scale).round()
      ..experience += ((progress.experience - experienceMark) * scale).round();
    for (final material in GameMaterial.values) {
      final earned = progress.materials[material]! - materialMarks[material]!;
      progress.materials[material] =
          progress.materials[material]! + (earned * scale).round();
    }
  }

  final materialsEarned = {
    for (final material in GameMaterial.values)
      material: progress.materials[material]! - materials[material]!,
  };
  // The circles use the materials that were there and those earned.
  progress.transmuter.update(seconds);
  // The miners dig only if the mine was open when the player left.
  if (levelBefore >= Balance.mineLevel) {
    progress.mine.update(seconds, away: true);
    // The forges use the ore that was there and that was dug.
    progress.forge.update(seconds);
  }

  if (!autoBefore && !defeated) {
    // The player chose this stage, for example to farm its material.
    battle.startRunAt(
      stageBefore,
      auto: false,
      highestLevel: offline.highestLevel,
    );
  } else {
    // When nothing was cleared, the hero stays where it was.
    battle.startRunAt(cleared > 0 ? cleared : stageBefore);
  }

  return OfflineReport(
    away: counted,
    capped: away > Balance.offlineMaxAway,
    gold: progress.gold - gold,
    materials: materialsEarned,
    orbs: {
      for (final m in GameMaterial.values)
        m: progress.transmuter.orbs[m]! - orbs[m]!,
    },
    ores: {for (final o in Ore.values) o: progress.mine.ores[o]! - ores[o]!},
    bars: {for (final o in Ore.values) o: progress.forge.bars[o]! - bars[o]!},
    mineEvents: levelBefore >= Balance.mineLevel
        ? progress.mine.events.length
        : 0,
    experience: progress.experience - experience,
    stageBefore: stageBefore,
    stageAfter: battle.level,
    levelBefore: levelBefore,
    levelAfter: progress.playerLevel.level,
  );
}
