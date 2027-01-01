import 'progress.dart';

/// Everything that is saved: what the player keeps, and where the run is.
class GameSave {
  GameSave({
    required this.progress,
    required this.level,
    required this.highestLevel,
    required this.health,
    required this.auto,
    this.savedAt,
  });

  /// Returns null when [json] is not a save this version understands.
  static GameSave? fromJson(Object? json) {
    // Older versions had gel instead of materials, no transmutationist or no
    // time. Progress.fromJson reads them all.
    final version = json is Map<String, dynamic> ? json['version'] : null;
    if (json is! Map<String, dynamic> ||
        version is! int ||
        version < 1 ||
        version > _version) {
      return null;
    }
    final progress = json['progress'];
    final run = json['run'];
    if (progress is! Map<String, dynamic> || run is! Map<String, dynamic>) {
      return null;
    }
    final level = run['level'];
    final highestLevel = run['highestLevel'];
    final health = run['health'];
    final auto = run['auto'];
    if (level is! int ||
        highestLevel is! int ||
        health is! num ||
        auto is! bool) {
      return null;
    }
    final savedAt = json['savedAt'];
    return GameSave(
      progress: Progress.fromJson(progress),
      level: level,
      highestLevel: highestLevel,
      health: health.toDouble(),
      auto: auto,
      savedAt: savedAt is int
          ? DateTime.fromMillisecondsSinceEpoch(savedAt, isUtc: true)
          : null,
    );
  }

  static const int _version = 10;

  final Progress progress;
  final int level;
  final int highestLevel;
  final double health;
  final bool auto;

  /// When the game was saved, to work out the time away. Null in old saves.
  final DateTime? savedAt;

  Map<String, dynamic> toJson() => {
    'version': _version,
    'savedAt': savedAt?.millisecondsSinceEpoch,
    'progress': progress.toJson(),
    'run': {
      'level': level,
      'highestLevel': highestLevel,
      'health': health,
      'auto': auto,
    },
  };
}
