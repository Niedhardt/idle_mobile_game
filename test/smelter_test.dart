import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';
import 'package:idle_mobile_game/game/model/smelter.dart';

void main() {
  final green = Balance.bars[SlimeColor.green]!;

  Smelter smelterWith(int greenGel) =>
      Smelter(materials: {for (final m in GameMaterial.values) m: 0})
        ..materials[GameMaterial.greenGel] = greenGel;

  test('nothing smelts before a bar is picked', () {
    final smelter = smelterWith(100)..update(1000);
    expect(smelter.bars.values, everyElement(0));
    expect(smelter.materials[GameMaterial.greenGel], 100);
  });

  test('blue bars also need green wings', () {
    final blue = Balance.bars[SlimeColor.blue]!.materials;
    final smelter =
        Smelter(
            materials: {for (final m in GameMaterial.values) m: 0},
            unlockedBars: 2,
          )
          ..materials[GameMaterial.blueGel] = blue[GameMaterial.blueGel]!
          ..select(SlimeColor.blue);
    expect(smelter.isSmelting(0), isFalse, reason: 'no wings yet');
    smelter.materials[GameMaterial.greenWing] = blue[GameMaterial.greenWing]!;
    smelter.update(0);
    expect(smelter.isSmelting(0), isTrue);
    expect(smelter.materials.values, everyElement(0));
  });

  test('a green bar takes its time and its gel', () {
    final smelter = smelterWith(green.materials[GameMaterial.greenGel]!)
      ..select(SlimeColor.green);
    expect(
      smelter.materials[GameMaterial.greenGel],
      0,
      reason: 'paid at the start',
    );
    expect(smelter.isSmelting(0), isTrue);

    smelter.update(green.seconds - 1);
    expect(smelter.bars[SlimeColor.green], 0);
    expect(smelter.secondsLeft(0), closeTo(1, 1e-9));

    smelter.update(1);
    expect(smelter.bars[SlimeColor.green], 1);
    expect(smelter.isSmelting(0), isFalse, reason: 'no gel for another');
  });

  test('bars smelt one after another while there is gel', () {
    final done = <SlimeColor>[];
    final smelter = smelterWith(green.materials[GameMaterial.greenGel]! * 3 + 1)
      ..onBarDone = done.add
      ..select(SlimeColor.green)
      ..update(green.seconds * 5);
    expect(smelter.bars[SlimeColor.green], 3);
    expect(done, hasLength(3));
    expect(smelter.materials[GameMaterial.greenGel], 1);
  });

  test('a furnace waits for gel, then starts by itself', () {
    final smelter = smelterWith(0)
      ..select(SlimeColor.green)
      ..update(10);
    expect(smelter.isSmelting(0), isFalse);
    smelter.materials[GameMaterial.greenGel] =
        green.materials[GameMaterial.greenGel]!;
    smelter.update(1);
    expect(smelter.isSmelting(0), isTrue);
  });

  test('tapping the furnace speeds it up a little', () {
    final smelter = smelterWith(green.materials[GameMaterial.greenGel]!)
      ..select(SlimeColor.green)
      ..help();
    expect(
      smelter.secondsLeft(0),
      closeTo(green.seconds * (1 - Balance.smeltTapShare), 1e-9),
    );
  });

  test('only green bars are unlocked for now', () {
    final smelter = smelterWith(100)..materials[GameMaterial.blueGel] = 100;
    smelter.select(SlimeColor.blue);
    expect(smelter.selected, isNull);
    expect(smelter.materials[GameMaterial.blueGel], 100);
  });

  test('a smelter in a save reads back the same, halfway through a bar', () {
    // Enough gel for two bars, and 5 over.
    final progress = Progress()
      ..materials[GameMaterial.greenGel] =
          green.materials[GameMaterial.greenGel]! * 2 + 5;
    progress.smelter
      ..select(SlimeColor.green)
      ..update(green.seconds + 12.5);
    final json = jsonDecode(jsonEncode(progress.toJson()));
    final copy = Progress.fromJson(json as Map<String, dynamic>);
    expect(copy.toJson(), progress.toJson());
    expect(copy.smelter.secondsLeft(0), closeTo(green.seconds - 12.5, 1e-9));

    // The copy smelts with its own gel.
    copy.smelter.update(green.seconds);
    expect(copy.smelter.bars[SlimeColor.green], 2);
    expect(copy.materials[GameMaterial.greenGel], 5);
    expect(progress.materials[GameMaterial.greenGel], 5);
  });

  test('a damaged smelter save is corrected', () {
    final progress = Progress.fromJson({
      'gels': {'green': 3},
      'smelter': {
        'bars': {'green': -4, 'blue': 'many'},
        'selected': 'nonsense',
        'furnaces': [99999, 'x', 5],
      },
    });
    expect(progress.smelter.bars.values, everyElement(0));
    expect(progress.smelter.selected, isNull);
    expect(progress.smelter.isSmelting(0), isFalse);
  });
}
