import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/level.dart';
import 'package:idle_mobile_game/game/model/monster.dart';

void main() {
  /// The wave as letters for the colours, such as "gggb".
  String wave(int level, int count) =>
      Level(level).enemies(count).map((m) => m.color.name[0]).join();

  const mixes = [
    'gggg', 'gggb', 'ggbb', 'gbbb', //
    'bbbb', 'bbbr', 'bbrr', 'brrr',
    'rrrr', 'rrrp', 'rrpp', 'rppp',
    'pppp',
  ];

  test('each kind of monster has 13 stages, up to 100% of purple', () {
    expect(Level.last, Level.stagesPerKind * MonsterKind.values.length);
    expect(
      [for (var level = 1; level <= Level.last; level++) wave(level, 4)],
      [...mixes, ...mixes],
    );
  });

  test('slimes are on stages 1 to 13, and bats on 14 to 26', () {
    for (var level = 1; level <= Level.last; level++) {
      final kind = level <= 13 ? MonsterKind.slime : MonsterKind.bat;
      expect(Level(level).kind, kind);
      expect(Level(level).enemies(4).map((m) => m.kind), everyElement(kind));
    }
  });

  test('uneven mixes round to the nearest enemy, with halves rounded up', () {
    expect(
      [for (var l = 1; l <= 5; l++) wave(l, 1)],
      ['g', 'g', 'b', 'b', 'b'],
    );
    expect(
      [for (var l = 1; l <= 5; l++) wave(l, 2)],
      ['gg', 'gb', 'gb', 'bb', 'bb'],
    );
    expect(
      [for (var l = 1; l <= 5; l++) wave(l, 3)],
      ['ggg', 'ggb', 'gbb', 'gbb', 'bbb'],
    );
  });

  test('every monster drops a material of its own kind and colour', () {
    for (final monster in Monster.values) {
      final material = Balance.monsters[monster]!.material;
      expect(material.kind, monster.kind);
      expect(material.color, monster.color);
    }
  });

  test('every monster has stats, and each is stronger than the last', () {
    final stats = [for (final m in Monster.values) Balance.monsters[m]!];
    for (var i = 1; i < stats.length; i++) {
      expect(stats[i].health, greaterThan(stats[i - 1].health));
      expect(stats[i].damage, greaterThan(stats[i - 1].damage));
    }
  });
}
