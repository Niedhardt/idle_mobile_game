import 'monster.dart';
import 'slime_color.dart';

/// One mix of enemies. Each kind of monster has its own stages: slimes on
/// stages 1 to 13, bats on 14 to 26. Within a kind it takes four stages to go
/// from one colour to the next: 100/0, 75/25, 50/50, 25/75, and then 100% of
/// the stronger colour.
class Level {
  const Level(this.number) : assert(number >= 1 && number <= last);

  static const int _levelsPerEnemy = 4;

  /// How many stages each kind of monster has.
  static const int stagesPerKind = 13;

  /// The last stage, with only the strongest monster. 2 is the number of
  /// kinds of monster, which a test checks.
  static const int last = stagesPerKind * 2;

  final int number;

  /// The kind of monster on this stage.
  MonsterKind get kind => MonsterKind.values[(number - 1) ~/ stagesPerKind];

  /// The enemies in a wave of [count], weakest first.
  List<Monster> enemies(int count) {
    final local = (number - 1) % stagesPerKind;
    final index = local ~/ _levelsPerEnemy;
    final step = local % _levelsPerEnemy;
    // Nearest whole enemy, with exact halves rounded up.
    final stronger = (count * step / _levelsPerEnemy).round();
    return [
      for (var i = 0; i < count; i++)
        Monster.of(
          kind,
          SlimeColor.values[i < count - stronger ? index : index + 1],
        ),
    ];
  }
}
