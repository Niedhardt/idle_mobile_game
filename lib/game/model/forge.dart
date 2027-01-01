import 'dart:math';

import '../balance.dart';
import 'game_material.dart';
import 'ore.dart';

/// The blacksmith's forges. Each bar takes ore and one orb of the same place
/// in the order, such as copper ore and a green gel orb. The forges smelt one
/// bar after another while there is ore and orbs, even while the player is
/// away.
class Forge {
  Forge({
    required this.ores,
    required this.orbs,
    int forges = Balance.startingForges,
    this.unlockedBars = 1,
  }) : _forges = List.filled(forges, null, growable: true);

  /// Reads a save. [ores] and [orbs] are where the bars are paid from.
  factory Forge.fromJson(
    Map<String, dynamic> json, {
    required Map<Ore, int> ores,
    required Map<GameMaterial, int> orbs,
    int forges = Balance.startingForges,
    int unlockedBars = 1,
  }) {
    final forge = Forge(
      ores: ores,
      orbs: orbs,
      forges: forges,
      unlockedBars: unlockedBars,
    );
    int read(Object? value) => value is int ? max(0, value) : 0;
    final bars = json['bars'];
    for (final ore in Ore.values) {
      forge.bars[ore] = bars is Map ? read(bars[ore.name]) : 0;
    }
    final selected = json['selected'];
    forge._selected = Ore.values
        .where((ore) => ore.name == selected && forge.isUnlocked(ore))
        .firstOrNull;
    final saved = json['forges'];
    if (saved is List && forge._selected != null) {
      final time = Balance.bars[forge._selected]!.seconds;
      for (final (i, elapsed) in saved.indexed) {
        // A forge with a number has a bar in it, and its ore and orb are
        // paid.
        if (i < forge._forges.length && elapsed is num) {
          forge._forges[i] = elapsed.toDouble().clamp(0, time);
        }
      }
    }
    return forge;
  }

  /// The orb a bar of [ore] takes: the one at the same place in the order.
  static GameMaterial orbFor(Ore ore) => GameMaterial.values[ore.index];

  /// Shared with the mine and the transmutationist, so smelting uses up the
  /// same ore and orbs.
  final Map<Ore, int> ores;
  final Map<GameMaterial, int> orbs;

  /// Bars of each ore.
  final Map<Ore, int> bars = {for (final ore in Ore.values) ore: 0};

  /// Seconds each forge has smelted its current bar, or null when it is
  /// empty. Counted in bar seconds, which pass faster with [speed].
  final List<double?> _forges;

  /// How many bars can be made, in the order of [Ore]: those whose ore the
  /// mine has reached.
  int unlockedBars;

  /// How many times faster than at the start the forges smelt.
  double speed = 1;

  Ore? _selected;

  /// Called when a bar is done.
  void Function(Ore bar)? onBarDone;

  Map<String, dynamic> toJson() => {
    'bars': {for (final ore in Ore.values) ore.name: bars[ore]},
    'selected': _selected?.name,
    'forges': _forges,
  };

  /// The bar being made, or null before the player picks one.
  Ore? get selected => _selected;

  int get forgeCount => _forges.length;

  /// Adds empty forges. Forges are never taken away.
  set forgeCount(int count) {
    while (_forges.length < count) {
      _forges.add(null);
    }
    _fill();
  }

  bool isUnlocked(Ore bar) => bar.index < unlockedBars;

  /// Whether forge [i] has a bar in it.
  bool isSmelting(int i) => _forges[i] != null;

  /// How far along forge [i]'s bar is, from 0 to 1.
  double fractionOf(int i) {
    final elapsed = _forges[i];
    return elapsed == null ? 0 : elapsed / Balance.bars[_selected]!.seconds;
  }

  /// Seconds until forge [i]'s bar is done, or null when it is empty.
  double? secondsLeft(int i) {
    final elapsed = _forges[i];
    return elapsed == null
        ? null
        : (Balance.bars[_selected]!.seconds - elapsed) / speed;
  }

  /// Whether there is enough ore and orbs for another bar of [bar].
  bool canAfford(Ore bar) =>
      ores[bar]! >= Balance.bars[bar]!.ore && orbs[orbFor(bar)]! >= 1;

  /// Switches to bars of [bar]. Bars that were not done are stopped, and
  /// their ore and orbs are given back.
  void select(Ore bar) {
    if (!isUnlocked(bar) || bar == _selected) {
      return;
    }
    stop();
    _selected = bar;
    _fill();
  }

  /// Stops smelting, so the ore is kept for other things, such as the next
  /// depth. Bars that were not done give back their ore and orbs.
  void stop() {
    final previous = _selected;
    for (var i = 0; i < _forges.length; i++) {
      if (_forges[i] != null) {
        ores[previous!] = ores[previous]! + Balance.bars[previous]!.ore;
        orbs[orbFor(previous)] = orbs[orbFor(previous)]! + 1;
        _forges[i] = null;
      }
    }
    _selected = null;
  }

  /// Tapping the forge. Takes a small share of a bar's time off every bar.
  void help() {
    final bar = _selected;
    if (bar != null) {
      update(Balance.smeltTapShare * Balance.bars[bar]!.seconds / speed);
    }
  }

  void update(double dt) {
    final bar = _selected;
    if (bar == null) {
      return;
    }
    final time = Balance.bars[bar]!.seconds;
    _fill();
    for (var i = 0; i < _forges.length; i++) {
      var left = dt * speed;
      // A long update can finish several bars in a row.
      while (_forges[i] != null && left > 0) {
        final elapsed = _forges[i]!;
        final step = min(left, time - elapsed);
        left -= step;
        if (elapsed + step >= time) {
          _forges[i] = null;
          bars[bar] = bars[bar]! + 1;
          onBarDone?.call(bar);
          _fillOne(i, bar);
        } else {
          _forges[i] = elapsed + step;
        }
      }
    }
  }

  /// Puts a bar into every empty forge, while there is ore and orbs.
  void _fill() {
    final bar = _selected;
    if (bar == null) {
      return;
    }
    for (var i = 0; i < _forges.length; i++) {
      _fillOne(i, bar);
    }
  }

  void _fillOne(int i, Ore bar) {
    if (_forges[i] == null && canAfford(bar)) {
      ores[bar] = ores[bar]! - Balance.bars[bar]!.ore;
      orbs[orbFor(bar)] = orbs[orbFor(bar)]! - 1;
      _forges[i] = 0;
    }
  }
}
