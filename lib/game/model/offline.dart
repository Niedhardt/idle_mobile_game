import 'dart:math';

import '../balance.dart';
import 'battle.dart';
import 'progress.dart';
import 'slime_color.dart';

/// What the game earned while it was closed.
class OfflineReport {
  OfflineReport({
    required this.away,
    required this.capped,
    required this.gold,
    required this.gels,
    required this.bars,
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

  /// Gel earned in the battle. The furnaces may have used some of it.
  final Map<SlimeColor, int> gels;
  final Map<SlimeColor, int> bars;
  final int experience;
  final int stageBefore;
  final int stageAfter;
  final int levelBefore;
  final int levelAfter;
}

/// Plays the time away at [Balance.offlineSpeed]: the battle with no finger,
/// and the furnaces. Adds what was earned to [progress] and starts a new run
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
  final gels = Map.of(progress.gels);
  final bars = Map.of(progress.smelter.bars);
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
    ..onEnemyKilled = (enemy) => progress.collectDrops(enemy.color, random);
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
  final gelMarks = Map.of(progress.gels);
  final experienceMark = progress.experience;
  offline.update(window);
  if (window > 0) {
    final scale = (seconds - played) / window;
    progress
      ..gold += ((progress.gold - goldMark) * scale).round()
      ..experience += ((progress.experience - experienceMark) * scale).round();
    for (final color in SlimeColor.values) {
      final earned = progress.gels[color]! - gelMarks[color]!;
      progress.gels[color] = progress.gels[color]! + (earned * scale).round();
    }
  }

  final gelsEarned = {
    for (final color in SlimeColor.values)
      color: progress.gels[color]! - gels[color]!,
  };
  // The furnaces use the gel that was there and the gel that was earned.
  progress.smelter.update(seconds);

  if (!autoBefore && !defeated) {
    // The player chose this stage, for example to farm its gel.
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
    gels: gelsEarned,
    bars: {
      for (final color in SlimeColor.values)
        color: progress.smelter.bars[color]! - bars[color]!,
    },
    experience: progress.experience - experience,
    stageBefore: stageBefore,
    stageAfter: battle.level,
    levelBefore: levelBefore,
    levelAfter: progress.playerLevel.level,
  );
}
