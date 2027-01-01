import 'dart:math';

import '../balance.dart';
import 'game_material.dart';
import 'slime_color.dart';

/// The transmutationist's circles. They transmute a material into orbs of
/// that material, such as green gel into green gel orbs, one orb after
/// another while there is material. They keep going while the player is in
/// the battle.
class Transmuter {
  Transmuter({
    required this.materials,
    int circles = Balance.startingCircles,
    this.unlockedOrbs = 1,
  }) : _circles = List.filled(circles, null, growable: true);

  /// Reads a save. [materials] is where the materials are taken from.
  factory Transmuter.fromJson(
    Map<String, dynamic> json, {
    required Map<GameMaterial, int> materials,
    int circles = Balance.startingCircles,
    int unlockedOrbs = 1,
  }) {
    final transmuter = Transmuter(
      materials: materials,
      circles: circles,
      unlockedOrbs: unlockedOrbs,
    );
    int read(Object? value) => value is int ? max(0, value) : 0;
    final orbs = json['orbs'];
    // Before version 9 there were bars of each colour instead of orbs. They
    // become gel orbs of the same colour.
    final bars = json['bars'];
    for (final material in GameMaterial.values) {
      transmuter.orbs[material] = orbs is Map ? read(orbs[material.name]) : 0;
    }
    if (bars is Map) {
      for (final color in SlimeColor.values) {
        final gel = _gelOf(color);
        transmuter.orbs[gel] = transmuter.orbs[gel]! + read(bars[color.name]);
      }
    }
    final selected = json['selected'];
    transmuter._selected = GameMaterial.values
        .where(
          (m) =>
              (m.name == selected ||
                  (m == _gelOfName(selected) && orbs is! Map)) &&
              transmuter.isUnlocked(m),
        )
        .firstOrNull;
    // Called furnaces before version 8.
    final saved = json['circles'] ?? json['furnaces'];
    if (saved is List && transmuter._selected != null) {
      final time = Balance.orbs[transmuter._selected]!.seconds;
      for (final (i, elapsed) in saved.indexed) {
        // A circle with a number has an orb in it, and its material is paid.
        if (i < transmuter._circles.length && elapsed is num) {
          transmuter._circles[i] = elapsed.toDouble().clamp(0, time);
        }
      }
    }
    return transmuter;
  }

  static GameMaterial _gelOf(SlimeColor color) => GameMaterial.values
      .firstWhere((m) => m.color == color && m.name.endsWith('Gel'));

  static GameMaterial? _gelOfName(Object? colorName) => SlimeColor.values
      .where((c) => c.name == colorName)
      .map(_gelOf)
      .firstOrNull;

  /// Shared with the player's progress, so transmuting uses up the same
  /// materials.
  final Map<GameMaterial, int> materials;

  /// Orbs of each material.
  final Map<GameMaterial, int> orbs = {
    for (final material in GameMaterial.values) material: 0,
  };

  /// Seconds each circle has transmuted its current orb, or null when it is
  /// empty.
  /// The time is counted in orb seconds, which pass faster with [speed].
  final List<double?> _circles;

  /// How many orbs can be made, in the order of [GameMaterial], starting
  /// with green gel.
  int unlockedOrbs;

  /// How many times faster than at the start the circles transmute.
  double speed = 1;

  /// The share of an orb's materials that is needed, from the upgrade for
  /// fewer materials. Never less than 1 material.
  double materialShare = 1;

  GameMaterial? _selected;

  /// Called when an orb is done.
  void Function(GameMaterial orb)? onOrbDone;

  Map<String, dynamic> toJson() => {
    'orbs': {for (final m in GameMaterial.values) m.name: orbs[m]},
    'selected': _selected?.name,
    'circles': _circles,
  };

  /// The orb being made, or null before the player picks one.
  GameMaterial? get selected => _selected;

  int get circleCount => _circles.length;

  /// Adds empty circles. Circles are never taken away.
  set circleCount(int count) {
    while (_circles.length < count) {
      _circles.add(null);
    }
    _fill();
  }

  bool isUnlocked(GameMaterial orb) => orb.index < unlockedOrbs;

  /// How much material one orb of [orb] takes now. Never less than 1.
  int materialsFor(GameMaterial orb) =>
      max(1, (Balance.orbs[orb]!.materials * materialShare).round());

  /// Whether circle [i] has an orb in it.
  bool isTransmuting(int i) => _circles[i] != null;

  /// How far along circle [i]'s orb is, from 0 to 1.
  double fractionOf(int i) {
    final elapsed = _circles[i];
    return elapsed == null ? 0 : elapsed / Balance.orbs[_selected]!.seconds;
  }

  /// Seconds until circle [i]'s orb is done, or null when it is empty.
  double? secondsLeft(int i) {
    final elapsed = _circles[i];
    return elapsed == null
        ? null
        : (Balance.orbs[_selected]!.seconds - elapsed) / speed;
  }

  /// Whether there is enough material for another orb of [orb].
  bool canAfford(GameMaterial orb) => materials[orb]! >= materialsFor(orb);

  /// Switches to orbs of [orb]. Orbs that were not done are stopped, and
  /// their material is given back.
  void select(GameMaterial orb) {
    if (!isUnlocked(orb) || orb == _selected) {
      return;
    }
    final previous = _selected;
    for (var i = 0; i < _circles.length; i++) {
      if (_circles[i] != null) {
        materials[previous!] = materials[previous]! + materialsFor(previous);
        _circles[i] = null;
      }
    }
    _selected = orb;
    _fill();
  }

  /// Tapping the circle. Takes a small share of an orb's time off every orb.
  void help() {
    final orb = _selected;
    if (orb != null) {
      update(Balance.transmuteTapShare * Balance.orbs[orb]!.seconds / speed);
    }
  }

  void update(double dt) {
    final orb = _selected;
    if (orb == null) {
      return;
    }
    final time = Balance.orbs[orb]!.seconds;
    _fill();
    for (var i = 0; i < _circles.length; i++) {
      var left = dt * speed;
      // A long update can finish several orbs in a row.
      while (_circles[i] != null && left > 0) {
        final elapsed = _circles[i]!;
        final step = min(left, time - elapsed);
        left -= step;
        if (elapsed + step >= time) {
          _circles[i] = null;
          orbs[orb] = orbs[orb]! + 1;
          onOrbDone?.call(orb);
          _fillOne(i, orb);
        } else {
          _circles[i] = elapsed + step;
        }
      }
    }
  }

  /// Puts an orb into every empty circle, while there is material.
  void _fill() {
    final orb = _selected;
    if (orb == null) {
      return;
    }
    for (var i = 0; i < _circles.length; i++) {
      _fillOne(i, orb);
    }
  }

  void _fillOne(int i, GameMaterial orb) {
    if (_circles[i] == null && canAfford(orb)) {
      materials[orb] = materials[orb]! - materialsFor(orb);
      _circles[i] = 0;
    }
  }
}
