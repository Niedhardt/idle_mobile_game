import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/model/transmuter.dart';

void main() {
  final green = Balance.bars[SlimeColor.green]!;

  Transmuter transmuterWith(int greenGel) =>
      Transmuter(materials: {for (final m in GameMaterial.values) m: 0})
        ..materials[GameMaterial.greenGel] = greenGel;

  test('nothing is transmuted before a bar is picked', () {
    final transmuter = transmuterWith(100)..update(1000);
    expect(transmuter.bars.values, everyElement(0));
    expect(transmuter.materials[GameMaterial.greenGel], 100);
  });

  test('blue bars also need green wings', () {
    final blue = Balance.bars[SlimeColor.blue]!.materials;
    final transmuter =
        Transmuter(
            materials: {for (final m in GameMaterial.values) m: 0},
            unlockedBars: 2,
          )
          ..materials[GameMaterial.blueGel] = blue[GameMaterial.blueGel]!
          ..select(SlimeColor.blue);
    expect(transmuter.isTransmuting(0), isFalse, reason: 'no wings yet');
    transmuter.materials[GameMaterial.greenWing] =
        blue[GameMaterial.greenWing]!;
    transmuter.update(0);
    expect(transmuter.isTransmuting(0), isTrue);
    expect(transmuter.materials.values, everyElement(0));
  });

  test('a green bar takes its time and its gel', () {
    final transmuter = transmuterWith(green.materials[GameMaterial.greenGel]!)
      ..select(SlimeColor.green);
    expect(
      transmuter.materials[GameMaterial.greenGel],
      0,
      reason: 'paid at the start',
    );
    expect(transmuter.isTransmuting(0), isTrue);

    transmuter.update(green.seconds - 1);
    expect(transmuter.bars[SlimeColor.green], 0);
    expect(transmuter.secondsLeft(0), closeTo(1, 1e-9));

    transmuter.update(1);
    expect(transmuter.bars[SlimeColor.green], 1);
    expect(transmuter.isTransmuting(0), isFalse, reason: 'no gel for another');
  });

  test('bars are transmuted one after another while there is gel', () {
    final done = <SlimeColor>[];
    final transmuter =
        transmuterWith(green.materials[GameMaterial.greenGel]! * 3 + 1)
          ..onBarDone = done.add
          ..select(SlimeColor.green)
          ..update(green.seconds * 5);
    expect(transmuter.bars[SlimeColor.green], 3);
    expect(done, hasLength(3));
    expect(transmuter.materials[GameMaterial.greenGel], 1);
  });

  test('a circle waits for gel, then starts by itself', () {
    final transmuter = transmuterWith(0)
      ..select(SlimeColor.green)
      ..update(10);
    expect(transmuter.isTransmuting(0), isFalse);
    transmuter.materials[GameMaterial.greenGel] =
        green.materials[GameMaterial.greenGel]!;
    transmuter.update(1);
    expect(transmuter.isTransmuting(0), isTrue);
  });

  test('tapping the circle speeds it up a little', () {
    final transmuter = transmuterWith(green.materials[GameMaterial.greenGel]!)
      ..select(SlimeColor.green)
      ..help();
    expect(
      transmuter.secondsLeft(0),
      closeTo(green.seconds * (1 - Balance.transmuteTapShare), 1e-9),
    );
  });

  test('only green bars are unlocked for now', () {
    final transmuter = transmuterWith(100)
      ..materials[GameMaterial.blueGel] = 100;
    transmuter.select(SlimeColor.blue);
    expect(transmuter.selected, isNull);
    expect(transmuter.materials[GameMaterial.blueGel], 100);
  });

  test('a transmuter in a save reads back the same, halfway through a bar', () {
    // Enough gel for two bars, and 5 over.
    final progress = Progress()
      ..materials[GameMaterial.greenGel] =
          green.materials[GameMaterial.greenGel]! * 2 + 5;
    progress.transmuter
      ..select(SlimeColor.green)
      ..update(green.seconds + 12.5);
    final json = jsonDecode(jsonEncode(progress.toJson()));
    final copy = Progress.fromJson(json as Map<String, dynamic>);
    expect(copy.toJson(), progress.toJson());
    expect(copy.transmuter.secondsLeft(0), closeTo(green.seconds - 12.5, 1e-9));

    // The copy transmutes with its own gel.
    copy.transmuter.update(green.seconds);
    expect(copy.transmuter.bars[SlimeColor.green], 2);
    expect(copy.materials[GameMaterial.greenGel], 5);
    expect(progress.materials[GameMaterial.greenGel], 5);
  });

  test('a damaged transmuter save is corrected', () {
    final progress = Progress.fromJson({
      'gels': {'green': 3},
      'transmuter': {
        'bars': {'green': -4, 'blue': 'many'},
        'selected': 'nonsense',
        'circles': [99999, 'x', 5],
      },
    });
    expect(progress.transmuter.bars.values, everyElement(0));
    expect(progress.transmuter.selected, isNull);
    expect(progress.transmuter.isTransmuting(0), isFalse);
  });
}
