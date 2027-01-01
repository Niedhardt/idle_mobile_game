import 'dart:math';

import '../balance.dart';

/// The player's level, worked out from all the experience they ever got.
/// It never goes down, not even after a defeat.
class PlayerLevel {
  PlayerLevel._(this.level, this.experience, this.needed);

  factory PlayerLevel.of(int totalExperience) {
    var level = 1;
    var left = max(0, totalExperience);
    while (left >= neededFor(level)) {
      left -= neededFor(level);
      level++;
    }
    return PlayerLevel._(level, left, neededFor(level));
  }

  /// The experience needed to go from [level] to the next one.
  static int neededFor(int level) =>
      (Balance.firstLevelExperience *
              pow(Balance.levelExperienceGrowth, level - 1))
          .round();

  final int level;

  /// Experience gained since reaching [level].
  final int experience;

  /// Experience needed for the next level.
  final int needed;

  /// How far along the way to the next level, from 0 to 1.
  double get fraction => experience / needed;
}
