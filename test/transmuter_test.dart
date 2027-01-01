import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/transmuter.dart';

void main() {
  final green = Balance.orbs[GameMaterial.greenGel]!;

  Transmuter transmuterWith(int greenGel) =>
      Transmuter(materials: {for (final m in GameMaterial.values) m: 0})
        ..materials[GameMaterial.greenGel] = greenGel;

  test('nothing is transmuted before an orb is picked', () {
    final transmuter = transmuterWith(100)..update(1000);
    expect(transmuter.orbs.values, everyElement(0));
    expect(transmuter.materials[GameMaterial.greenGel], 100);
  });

  test('higher materials always need more for an orb', () {
    final amounts = [
      for (final m in GameMaterial.values) Balance.orbs[m]!.materials,
    ];
    for (var i = 1; i < amounts.length; i++) {
      expect(amounts[i], greaterThan(amounts[i - 1]));
    }
  });

  test('each material makes orbs of its own, such as green wing orbs', () {
    final wing = Balance.orbs[GameMaterial.greenWing]!;
    final transmuter =
        Transmuter(
            materials: {for (final m in GameMaterial.values) m: 0},
            unlockedOrbs: GameMaterial.values.length,
          )
          ..materials[GameMaterial.greenWing] = wing.materials
          ..select(GameMaterial.greenWing)
          ..update(wing.seconds);
    expect(transmuter.orbs[GameMaterial.greenWing], 1);
    expect(transmuter.orbs[GameMaterial.greenGel], 0);
    expect(transmuter.materials.values, everyElement(0));
  });

  test('a green gel orb takes its time and its gel', () {
    final transmuter = transmuterWith(green.materials)
      ..select(GameMaterial.greenGel);
    expect(
      transmuter.materials[GameMaterial.greenGel],
      0,
      reason: 'paid at the start',
    );
    expect(transmuter.isTransmuting(0), isTrue);

    transmuter.update(green.seconds - 1);
    expect(transmuter.orbs[GameMaterial.greenGel], 0);
    expect(transmuter.secondsLeft(0), closeTo(1, 1e-9));

    transmuter.update(1);
    expect(transmuter.orbs[GameMaterial.greenGel], 1);
    expect(transmuter.isTransmuting(0), isFalse, reason: 'no gel for another');
  });

  test('orbs are made one after another while there is gel', () {
    final done = <GameMaterial>[];
    final transmuter = transmuterWith(green.materials * 3 + 1)
      ..onOrbDone = done.add
      ..select(GameMaterial.greenGel)
      ..update(green.seconds * 5);
    expect(transmuter.orbs[GameMaterial.greenGel], 3);
    expect(done, hasLength(3));
    expect(transmuter.materials[GameMaterial.greenGel], 1);
  });

  test('fewer materials lowers the price, but never below 1', () {
    final transmuter = transmuterWith(0)..materialShare = 0.5;
    expect(
      transmuter.materialsFor(GameMaterial.greenGel),
      green.materials ~/ 2,
    );
    transmuter.materialShare = 0;
    expect(transmuter.materialsFor(GameMaterial.greenGel), 1);
  });

  test('a circle waits for gel, then starts by itself', () {
    final transmuter = transmuterWith(0)
      ..select(GameMaterial.greenGel)
      ..update(10);
    expect(transmuter.isTransmuting(0), isFalse);
    transmuter.materials[GameMaterial.greenGel] = green.materials;
    transmuter.update(1);
    expect(transmuter.isTransmuting(0), isTrue);
  });

  test('tapping the circle speeds it up a little', () {
    final transmuter = transmuterWith(green.materials)
      ..select(GameMaterial.greenGel)
      ..help();
    expect(
      transmuter.secondsLeft(0),
      closeTo(green.seconds * (1 - Balance.transmuteTapShare), 1e-9),
    );
  });

  test('only green gel orbs are unlocked at first', () {
    final transmuter = transmuterWith(100)
      ..materials[GameMaterial.blueGel] = 100;
    transmuter.select(GameMaterial.blueGel);
    expect(transmuter.selected, isNull);
    expect(transmuter.materials[GameMaterial.blueGel], 100);
    transmuter.select(GameMaterial.greenWing);
    expect(transmuter.selected, isNull);
  });

  test(
    'a transmuter in a save reads back the same, halfway through an orb',
    () {
      // Enough gel for two orbs, and 5 over.
      final progress = Progress()
        ..materials[GameMaterial.greenGel] = green.materials * 2 + 5;
      progress.transmuter
        ..select(GameMaterial.greenGel)
        ..update(green.seconds + 12.5);
      final json = jsonDecode(jsonEncode(progress.toJson()));
      final copy = Progress.fromJson(json as Map<String, dynamic>);
      expect(copy.toJson(), progress.toJson());
      expect(
        copy.transmuter.secondsLeft(0),
        closeTo(green.seconds - 12.5, 1e-9),
      );

      // The copy transmutes with its own gel.
      copy.transmuter.update(green.seconds);
      expect(copy.transmuter.orbs[GameMaterial.greenGel], 2);
      expect(copy.materials[GameMaterial.greenGel], 5);
      expect(progress.materials[GameMaterial.greenGel], 5);
    },
  );

  test('a damaged transmuter save is corrected', () {
    final progress = Progress.fromJson({
      'gels': {'green': 3},
      'transmuter': {
        'orbs': {'greenGel': -4, 'blueGel': 'many'},
        'selected': 'nonsense',
        'circles': [99999, 'x', 5],
      },
    });
    expect(progress.transmuter.orbs.values, everyElement(0));
    expect(progress.transmuter.selected, isNull);
    expect(progress.transmuter.isTransmuting(0), isFalse);
  });
}
