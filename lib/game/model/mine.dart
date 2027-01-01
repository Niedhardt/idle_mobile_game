import 'dart:math';

import '../balance.dart';
import 'ore.dart';

/// Something that happens in the mine now and then. It only ever gives a
/// reward, and waits until the player comes to take it.
enum MineEvent {
  /// Tap the gems for a big burst of ore.
  gemCave,

  /// Find the kitten, who then digs too for a while.
  lostKitten,

  /// Gold or orbs.
  treasureCart,

  /// Digging goes twice as fast for a while.
  friendlyMole,
}

/// A glowing vein on the rock face, broken by tapping it.
class Vein {
  Vein(this.spot);

  /// Where on the rock face it is, from 0 to [Balance.veinSpots] - 1.
  final int spot;

  /// Taps so far.
  int taps = 0;

  /// Seconds since it appeared. It fades after [Balance.veinSeconds].
  double age = 0;
}

/// The mine: miners assigned to depths dig ore without stopping, even while
/// the player is in the battle or away. Each ore has
/// [Balance.depthsPerOre] depths. A deeper depth gives more ore in each haul
/// but takes longer, and gives more ore per second overall.
///
/// Rich veins appear while the player watches the mine, and events happen
/// now and then, even while away.
class Mine {
  Mine({
    int miners = Balance.startingMiners,
    int unlockedDepths = 1,
    Random? random,
  }) : _unlockedDepths = unlockedDepths.clamp(1, depthCount),
       _random = random ?? Random() {
    minerCount = miners;
    _untilEvent = _eventWait();
    _untilVein = _veinWait();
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
    final events = json['events'];
    if (events is List) {
      mine.events.addAll(
        events
            .map((name) => MineEvent.values.where((e) => e.name == name))
            .expand((found) => found)
            .take(Balance.maxWaitingEvents),
      );
    }
    double seconds(Object? value, double most) =>
        value is num ? value.toDouble().clamp(0, most) : 0;
    final untilEvent = json['untilEvent'];
    if (untilEvent is num) {
      mine._untilEvent = seconds(untilEvent, Balance.eventInterval * 2);
    }
    mine
      ..kittenSeconds = seconds(json['kitten'], double.infinity)
      ..moleSeconds = seconds(json['mole'], double.infinity);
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

  final Random _random;

  /// Events waiting for the player, oldest first.
  final List<MineEvent> events = [];

  /// Called when an event happens.
  void Function(MineEvent event)? onEvent;

  double _untilEvent = 0;

  /// The vein on the rock face, or null when there is none.
  Vein? vein;

  /// Average seconds between veins, from the upgrade for rich veins.
  double veinInterval = Balance.veinInterval;
  double _untilVein = 0;

  /// Whether the player is looking at the mine. Veins only appear then.
  bool watching = false;

  /// Seconds the lost kitten keeps digging, at the deepest depth.
  double kittenSeconds = 0;

  /// Seconds the friendly mole keeps digging twice as fast.
  double moleSeconds = 0;

  Map<String, dynamic> toJson() => {
    'ores': {for (final ore in Ore.values) ore.name: ores[ore]},
    'miners': _assigned.take(_unlockedDepths).toList(),
    'progress': _progress.take(_unlockedDepths).toList(),
    'events': [for (final event in events) event.name],
    'untilEvent': _untilEvent,
    'kitten': kittenSeconds,
    'mole': moleSeconds,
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
    final diggers = diggersAt(depth);
    return diggers == 0
        ? null
        : (1 - _progress[depth]) * secondsAt(depth) / (diggers * digSpeed);
  }

  /// Ore of each kind dug in a second, with every miner where they are.
  Map<Ore, double> get orePerSecond {
    final rates = {for (final ore in Ore.values) ore: 0.0};
    for (var depth = 0; depth < _unlockedDepths; depth++) {
      final ore = oreAt(depth);
      rates[ore] =
          rates[ore]! + diggersAt(depth) * orePerSecondAt(depth) * digSpeed;
    }
    return rates;
  }

  /// The deepest depth that is open, counted from 0.
  int get deepestDepth => _unlockedDepths - 1;

  /// Miners digging at [depth], with the kitten at the deepest depth.
  int diggersAt(int depth) =>
      _assigned[depth] + (kittenSeconds > 0 && depth == deepestDepth ? 1 : 0);

  /// How fast the miners dig now, with the friendly mole.
  double get digSpeed => speed * (moleSeconds > 0 ? Balance.moleSpeed : 1);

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

  /// Digs for [dt] seconds, and lets veins and events happen. While [away],
  /// no veins appear and no one is told about events.
  void update(double dt, {bool away = false}) {
    _updateEvents(dt, away: away);
    if (!away) {
      _updateVein(dt);
    }
    // The kitten and the mole stop in the middle of a long update.
    while (dt > 0) {
      var step = dt;
      if (kittenSeconds > 0) {
        step = min(step, kittenSeconds);
      }
      if (moleSeconds > 0) {
        step = min(step, moleSeconds);
      }
      _dig(step);
      kittenSeconds = max(0, kittenSeconds - step);
      moleSeconds = max(0, moleSeconds - step);
      dt -= step;
    }
  }

  void _dig(double dt) {
    for (var depth = 0; depth < _unlockedDepths; depth++) {
      final miners = diggersAt(depth);
      if (miners == 0) {
        continue;
      }
      final done = _progress[depth] + dt * digSpeed * miners / secondsAt(depth);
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

  // Events.

  /// Seconds until the next event: on average [Balance.eventInterval].
  double _eventWait() => Balance.eventInterval * (0.5 + _random.nextDouble());

  void _updateEvents(double dt, {required bool away}) {
    _untilEvent -= dt;
    while (_untilEvent <= 0) {
      _untilEvent += _eventWait();
      if (events.length < Balance.maxWaitingEvents) {
        final event =
            MineEvent.values[_random.nextInt(MineEvent.values.length)];
        events.add(event);
        if (!away) {
          onEvent?.call(event);
        }
      }
    }
  }

  /// Starts [event] at once, for the testing tools.
  void startEvent(MineEvent event) {
    events.add(event);
    onEvent?.call(event);
  }

  /// Takes [event] off the waiting list, once its reward is given.
  void finish(MineEvent event) => events.remove(event);

  /// Ore in a reward of [hauls] hauls of the deepest depth.
  int hauledOre(int hauls) => hauls * haulAt(deepestDepth);

  /// The ore of the deepest depth, which veins and gems give.
  Ore get deepestOre => oreAt(deepestDepth);

  /// Gives ore from the deepest depth, such as from a gem cave.
  void addOre(int amount) => ores[deepestOre] = ores[deepestOre]! + amount;

  /// The lost kitten was found, and digs too.
  void addKitten() => kittenSeconds += Balance.kittenSeconds;

  /// The friendly mole came, and the miners dig faster.
  void addMole() => moleSeconds += Balance.moleSeconds;

  // Veins.

  /// Seconds until the next vein: on average [veinInterval].
  double _veinWait() => veinInterval * (0.5 + _random.nextDouble());

  void _updateVein(double dt) {
    final vein = this.vein;
    if (vein != null) {
      vein.age += dt;
      if (vein.age >= Balance.veinSeconds) {
        this.vein = null;
        _untilVein = _veinWait();
      }
      return;
    }
    if (!watching) {
      return;
    }
    _untilVein -= dt;
    if (_untilVein <= 0) {
      startVein();
    }
  }

  /// Puts a vein on the rock face, at once when called by the testing tools.
  void startVein() {
    vein = Vein(_random.nextInt(Balance.veinSpots));
    _untilVein = _veinWait();
  }

  /// Taps the vein. Returns the ore it gave when this tap broke it, or null.
  int? tapVein() {
    final vein = this.vein;
    if (vein == null) {
      return null;
    }
    vein.taps++;
    if (vein.taps < Balance.veinTaps) {
      return null;
    }
    this.vein = null;
    _untilVein = _veinWait();
    final amount = hauledOre(Balance.veinHauls);
    addOre(amount);
    return amount;
  }
}
