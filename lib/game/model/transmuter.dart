import 'dart:math';

import '../balance.dart';
import 'game_material.dart';
import 'slime_color.dart';

/// The transmutationist's circles. They transmute materials into bars, one bar
/// after
/// another, while there are materials. They keep going while the
/// player is in the battle.
class Transmuter {
  Transmuter({
    required this.materials,
    int circles = Balance.startingCircles,
    this.unlockedBars = 1,
  }) : _circles = List.filled(circles, null, growable: true);

  /// Reads a save. [materials] is where the materials are taken from.
  factory Transmuter.fromJson(
    Map<String, dynamic> json, {
    required Map<GameMaterial, int> materials,
    int circles = Balance.startingCircles,
    int unlockedBars = 1,
  }) {
    final transmuter = Transmuter(
      materials: materials,
      circles: circles,
      unlockedBars: unlockedBars,
    );
    final bars = json['bars'];
    for (final color in SlimeColor.values) {
      final count = bars is Map ? bars[color.name] : null;
      transmuter.bars[color] = count is int ? max(0, count) : 0;
    }
    final selected = json['selected'];
    transmuter._selected = SlimeColor.values
        .where((c) => c.name == selected && transmuter.isUnlocked(c))
        .firstOrNull;
    // Called furnaces before version 8.
    final saved = json['circles'] ?? json['furnaces'];
    if (saved is List && transmuter._selected != null) {
      final time = Balance.bars[transmuter._selected]!.seconds;
      for (final (i, elapsed) in saved.indexed) {
        // A circle with a number has a bar in it, and its materials are paid.
        if (i < transmuter._circles.length && elapsed is num) {
          transmuter._circles[i] = elapsed.toDouble().clamp(0, time);
        }
      }
    }
    return transmuter;
  }

  /// Shared with the player's progress, so transmuting uses up the same
  /// materials.
  final Map<GameMaterial, int> materials;

  /// Bars of each colour.
  final Map<SlimeColor, int> bars = {
    for (final color in SlimeColor.values) color: 0,
  };

  /// Seconds each circle has transmuted its current bar, or null when it is
  /// empty.
  /// The time is counted in bar seconds, which pass faster with [speed].
  final List<double?> _circles;

  /// How many colours of bar can be transmuted, starting with green.
  int unlockedBars;

  /// How many times faster than at the start the circles transmute.
  double speed = 1;

  SlimeColor? _selected;

  /// Called when a bar is done.
  void Function(SlimeColor color)? onBarDone;

  Map<String, dynamic> toJson() => {
    'bars': {for (final c in SlimeColor.values) c.name: bars[c]},
    'selected': _selected?.name,
    'circles': _circles,
  };

  /// The bar being transmuted, or null before the player picks one.
  SlimeColor? get selected => _selected;

  int get circleCount => _circles.length;

  /// Adds empty circles. Circles are never taken away.
  set circleCount(int count) {
    while (_circles.length < count) {
      _circles.add(null);
    }
    _fill();
  }

  bool isUnlocked(SlimeColor color) => color.index < unlockedBars;

  /// Whether circle [i] has a bar in it.
  bool isTransmuting(int i) => _circles[i] != null;

  /// How far along circle [i]'s bar is, from 0 to 1.
  double fractionOf(int i) {
    final elapsed = _circles[i];
    return elapsed == null ? 0 : elapsed / Balance.bars[_selected]!.seconds;
  }

  /// Seconds until circle [i]'s bar is done, or null when it is empty.
  double? secondsLeft(int i) {
    final elapsed = _circles[i];
    return elapsed == null
        ? null
        : (Balance.bars[_selected]!.seconds - elapsed) / speed;
  }

  /// Whether there are enough materials for another bar of [color].
  bool canAfford(SlimeColor color) => Balance.bars[color]!.materials.entries
      .every((cost) => materials[cost.key]! >= cost.value);

  /// Adds [sign] times the materials of a bar of [color]: -1 pays for it,
  /// 1 gives them back.
  void _addMaterials(SlimeColor color, int sign) {
    for (final MapEntry(key: material, value: amount)
        in Balance.bars[color]!.materials.entries) {
      materials[material] = materials[material]! + sign * amount;
    }
  }

  /// Switches to bars of [color]. Bars that were not done are stopped, and
  /// their materials are given back.
  void select(SlimeColor color) {
    if (!isUnlocked(color) || color == _selected) {
      return;
    }
    final previous = _selected;
    for (var i = 0; i < _circles.length; i++) {
      if (_circles[i] != null) {
        _addMaterials(previous!, 1);
        _circles[i] = null;
      }
    }
    _selected = color;
    _fill();
  }

  /// Tapping the circle. Takes a small share of a bar's time off every bar.
  void help() {
    final color = _selected;
    if (color != null) {
      update(Balance.transmuteTapShare * Balance.bars[color]!.seconds / speed);
    }
  }

  void update(double dt) {
    final color = _selected;
    if (color == null) {
      return;
    }
    final time = Balance.bars[color]!.seconds;
    _fill();
    for (var i = 0; i < _circles.length; i++) {
      var left = dt * speed;
      // A long update can finish several bars in a row.
      while (_circles[i] != null && left > 0) {
        final elapsed = _circles[i]!;
        final step = min(left, time - elapsed);
        left -= step;
        if (elapsed + step >= time) {
          _circles[i] = null;
          bars[color] = bars[color]! + 1;
          onBarDone?.call(color);
          _fillOne(i, color);
        } else {
          _circles[i] = elapsed + step;
        }
      }
    }
  }

  /// Puts a bar into every empty circle, while there are materials.
  void _fill() {
    final color = _selected;
    if (color == null) {
      return;
    }
    for (var i = 0; i < _circles.length; i++) {
      _fillOne(i, color);
    }
  }

  void _fillOne(int i, SlimeColor color) {
    if (_circles[i] == null && canAfford(color)) {
      _addMaterials(color, -1);
      _circles[i] = 0;
    }
  }
}
