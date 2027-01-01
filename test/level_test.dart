import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/level.dart';
import 'package:idle_mobile_game/game/model/slime_color.dart';

void main() {
  /// The wave as letters, such as "gggb".
  String wave(int level, int count) =>
      Level(level).enemies(count).map((color) => color.name[0]).join();

  test('each mix is its own level, up to 100% of the last colour', () {
    expect(
      [for (var level = 1; level <= Level.last; level++) wave(level, 4)],
      [
        'gggg', 'gggb', 'ggbb', 'gbbb', //
        'bbbb', 'bbbr', 'bbrr', 'brrr',
        'rrrr', 'rrrp', 'rrpp', 'rppp',
        'pppp',
      ],
    );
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

  test('every slime has stats, and each colour is stronger than the last', () {
    final stats = [for (final c in SlimeColor.values) Balance.slimes[c]!];
    for (var i = 1; i < stats.length; i++) {
      expect(stats[i].health, greaterThan(stats[i - 1].health));
      expect(stats[i].damage, greaterThan(stats[i - 1].damage));
    }
  });
}
