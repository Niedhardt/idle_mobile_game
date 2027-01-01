import 'dart:math';

import '../balance.dart';
import 'ore.dart';

/// The mine: miners assigned to depths dig ore without stopping, even while
/// the player is in the battle or away. Each ore has
/// [Balance.depthsPerOre] depths. A deeper depth gives more ore in each haul
/// but takes longer, and gives more ore per second overall.
class Mine {
  Mine({int miners = Balance.startingMiners, int unlockedDepths = 1})
    : _unlockedDepths = unlockedDepths.clamp(1, depthCount) {
    minerCount = miners;
  }

  /// Reads a save. [miners] and [unlockedDepths] come from the upgrades.
  factory Mine.fromJson(
    Map<String, dynamic> json, {
    int miners = Balance.startingMiners,
    int unlockedDepths = 1,
  }) {
    int read(Object? value) => value is int ? max(0, value) : 0;
    // Without miners first, so the new ones do not all go to the deepest
    // depth.
    final mine = Mine(miners: 0, unlockedDepths: unlockedDepths);
    final ores = json['ores'];
    for (final ore in Ore.values) {
      mine.ores[ore] = ores is Map ? read(ores[ore.name]) : 0;
    }
    final assigned = json['miners'];
    final progress = json['progress'];
    for (var depth = 0; depth < mine.unlockedDepths; depth++) {
      // No more miners than the player has.
      final placed = mine._assigned.fold(0, (sum, n) => sum + n);
      mine._assigned[depth] = assigned is List && depth < assigned.length
          ? min(read(assigned[depth]), miners - placed)
          : 0;
      final done = progress is List && depth < progress.length
          ? progress[depth]
          : null;
      mine._progress[depth] = done is num ? done.toDouble().clamp(0, 1) : 0;
    }
    // Miners the save has no place for are idle.
    mine._minerCount = miners;
    return mine;
  }

  /// Every depth, of every ore.
  static final int depthCount = Ore.values.length * Balance.depthsPerOre;

  /// The ore at [depth], counted from 0.
  static Ore oreAt(int depth) => Ore.values[depth ~/ Balance.depthsPerOre];

  /// Which depth of its ore [depth] is, from 0 to [Balance.depthsPerOre] - 1.
  static int stepAt(int depth) => depth % Balance.depthsPerOre;

  /// Seconds one miner takes for one haul at [depth], before digging speed.
  static double secondsAt(int depth) =>
      Balance.oreSeconds[oreAt(depth)]! * Balance.depthSeconds[stepAt(depth)];

  /// Ore in one haul at [depth].
  static int haulAt(int depth) => Balance.depthHauls[stepAt(depth)];

  /// Ore one miner digs in a second at [depth], before digging speed.
  static double orePerSecondAt(int depth) => haulAt(depth) / secondsAt(depth);

  /// Ore the player has.
  final Map<Ore, int> ores = {for (final ore in Ore.values) ore: 0};

  /// Miners at each depth, counted from 0.
  late final List<int> _assigned = List.filled(depthCount, 0);

  /// How far along each depth's next haul is, from 0 to 1. Shared by the
  /// miners there, so moving a miner keeps what was dug.
  late final List<double> _progress = List.filled(depthCount, 0);

  int _minerCount = 0;
  int _unlockedDepths;

  /// How many times faster than at the start the miners dig.
  double speed = 1;

  /// Called when a haul comes up, with its ore and amount.
  void Function(Ore ore, int amount)? onHaul;

  Map<String, dynamic> toJson() => {
    'ores': {for (final ore in Ore.values) ore.name: ores[ore]},
    'miners': _assigned.take(_unlockedDepths).toList(),
    'progress': _progress.take(_unlockedDepths).toList(),
  };

  /// All the miners, at a depth or idle.
  int get minerCount => _minerCount;

  /// Adds miners, who go to the deepest depth. Miners are never taken away.
  set minerCount(int count) {
    if (count > _minerCount) {
      _assigned[_unlockedDepths - 1] += count - _minerCount;
      _minerCount = count;
    }
  }

  /// How many depths can be mined, from the top.
  int get unlockedDepths => _unlockedDepths;

  /// Opens more depths. Depths are never closed.
  set unlockedDepths(int count) =>
      _unlockedDepths = max(_unlockedDepths, min(count, depthCount));

  bool isUnlocked(int depth) => depth < _unlockedDepths;

  /// Miners at [depth].
  int minersAt(int depth) => _assigned[depth];

  /// Miners not at any depth.
  int get idleMiners => _minerCount - _assigned.fold(0, (sum, n) => sum + n);

  /// How far along [depth]'s next haul is, from 0 to 1.
  double progressAt(int depth) => _progress[depth];

  /// Seconds until [depth]'s next haul, or null when nobody digs there.
  double? secondsLeftAt(int depth) {
    final miners = _assigned[depth];
    return miners == 0
        ? null
        : (1 - _progress[depth]) * secondsAt(depth) / (miners * speed);
  }

  /// Ore of each kind dug in a second, with every miner where they are.
  Map<Ore, double> get orePerSecond {
    final rates = {for (final ore in Ore.values) ore: 0.0};
    for (var depth = 0; depth < _unlockedDepths; depth++) {
      final ore = oreAt(depth);
      rates[ore] =
          rates[ore]! + _assigned[depth] * orePerSecondAt(depth) * speed;
    }
    return rates;
  }

  bool canAdd(int depth) => isUnlocked(depth) && idleMiners > 0;

  /// Sends an idle miner to [depth].
  void add(int depth) {
    if (canAdd(depth)) {
      _assigned[depth]++;
    }
  }

  /// Takes a miner away from [depth], to be idle.
  void remove(int depth) {
    if (_assigned[depth] > 0) {
      _assigned[depth]--;
    }
  }

  /// Moves every miner to [depth].
  void moveAllTo(int depth) {
    if (!isUnlocked(depth)) {
      return;
    }
    _assigned.fillRange(0, depthCount, 0);
    _assigned[depth] = _minerCount;
  }

  void update(double dt) {
    for (var depth = 0; depth < _unlockedDepths; depth++) {
      final miners = _assigned[depth];
      if (miners == 0) {
        continue;
      }
      final done = _progress[depth] + dt * speed * miners / secondsAt(depth);
      final hauls = done.floor();
      _progress[depth] = done - hauls;
      if (hauls > 0) {
        final ore = oreAt(depth);
        final amount = hauls * haulAt(depth);
        ores[ore] = ores[ore]! + amount;
        onHaul?.call(ore, amount);
      }
    }
  }
}
