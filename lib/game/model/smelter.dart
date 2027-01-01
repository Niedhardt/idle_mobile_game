import 'dart:math';

import '../balance.dart';
import 'game_material.dart';
import 'slime_color.dart';

/// The blacksmith's furnaces. They smelt materials into bars, one bar after
/// another, while there are materials. They keep going while the
/// player is in the battle.
class Smelter {
  Smelter({
    required this.materials,
    int furnaces = Balance.startingFurnaces,
    this.unlockedBars = 1,
  }) : _furnaces = List.filled(furnaces, null, growable: true);

  /// Reads a save. [materials] is where the materials are taken from.
  factory Smelter.fromJson(
    Map<String, dynamic> json, {
    required Map<GameMaterial, int> materials,
    int furnaces = Balance.startingFurnaces,
    int unlockedBars = 1,
  }) {
    final smelter = Smelter(
      materials: materials,
      furnaces: furnaces,
      unlockedBars: unlockedBars,
    );
    final bars = json['bars'];
    for (final color in SlimeColor.values) {
      final count = bars is Map ? bars[color.name] : null;
      smelter.bars[color] = count is int ? max(0, count) : 0;
    }
    final selected = json['selected'];
    smelter._selected = SlimeColor.values
        .where((c) => c.name == selected && smelter.isUnlocked(c))
        .firstOrNull;
    final saved = json['furnaces'];
    if (saved is List && smelter._selected != null) {
      final time = Balance.bars[smelter._selected]!.seconds;
      for (final (i, elapsed) in saved.indexed) {
        // A furnace with a number has a bar in it, and its materials are paid.
        if (i < smelter._furnaces.length && elapsed is num) {
          smelter._furnaces[i] = elapsed.toDouble().clamp(0, time);
        }
      }
    }
    return smelter;
  }

  /// Shared with the player's progress, so smelting uses up the same
  /// materials.
  final Map<GameMaterial, int> materials;

  /// Bars of each colour.
  final Map<SlimeColor, int> bars = {
    for (final color in SlimeColor.values) color: 0,
  };

  /// Seconds each furnace has smelted its current bar, or null when it is
  /// empty.
  /// The time is counted in bar seconds, which pass faster with [speed].
  final List<double?> _furnaces;

  /// How many colours of bar can be smelted, starting with green.
  int unlockedBars;

  /// How many times faster than at the start the furnaces smelt.
  double speed = 1;

  SlimeColor? _selected;

  /// Called when a bar is done.
  void Function(SlimeColor color)? onBarDone;

  Map<String, dynamic> toJson() => {
    'bars': {for (final c in SlimeColor.values) c.name: bars[c]},
    'selected': _selected?.name,
    'furnaces': _furnaces,
  };

  /// The bar being smelted, or null before the player picks one.
  SlimeColor? get selected => _selected;

  int get furnaceCount => _furnaces.length;

  /// Adds empty furnaces. Furnaces are never taken away.
  set furnaceCount(int count) {
    while (_furnaces.length < count) {
      _furnaces.add(null);
    }
    _fill();
  }

  bool isUnlocked(SlimeColor color) => color.index < unlockedBars;

  /// Whether furnace [i] has a bar in it.
  bool isSmelting(int i) => _furnaces[i] != null;

  /// How far along furnace [i]'s bar is, from 0 to 1.
  double fractionOf(int i) {
    final elapsed = _furnaces[i];
    return elapsed == null ? 0 : elapsed / Balance.bars[_selected]!.seconds;
  }

  /// Seconds until furnace [i]'s bar is done, or null when it is empty.
  double? secondsLeft(int i) {
    final elapsed = _furnaces[i];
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
    for (var i = 0; i < _furnaces.length; i++) {
      if (_furnaces[i] != null) {
        _addMaterials(previous!, 1);
        _furnaces[i] = null;
      }
    }
    _selected = color;
    _fill();
  }

  /// Tapping the furnace. Takes a small share of a bar's time off every bar.
  void help() {
    final color = _selected;
    if (color != null) {
      update(Balance.smeltTapShare * Balance.bars[color]!.seconds / speed);
    }
  }

  void update(double dt) {
    final color = _selected;
    if (color == null) {
      return;
    }
    final time = Balance.bars[color]!.seconds;
    _fill();
    for (var i = 0; i < _furnaces.length; i++) {
      var left = dt * speed;
      // A long update can finish several bars in a row.
      while (_furnaces[i] != null && left > 0) {
        final elapsed = _furnaces[i]!;
        final step = min(left, time - elapsed);
        left -= step;
        if (elapsed + step >= time) {
          _furnaces[i] = null;
          bars[color] = bars[color]! + 1;
          onBarDone?.call(color);
          _fillOne(i, color);
        } else {
          _furnaces[i] = elapsed + step;
        }
      }
    }
  }

  /// Puts a bar into every empty furnace, while there are materials.
  void _fill() {
    final color = _selected;
    if (color == null) {
      return;
    }
    for (var i = 0; i < _furnaces.length; i++) {
      _fillOne(i, color);
    }
  }

  void _fillOne(int i, SlimeColor color) {
    if (_furnaces[i] == null && canAfford(color)) {
      _addMaterials(color, -1);
      _furnaces[i] = 0;
    }
  }
}
