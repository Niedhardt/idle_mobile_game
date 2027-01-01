import 'slime_color.dart';

/// One mix of enemies. It takes four levels to go from one enemy to the next:
/// 100/0, 75/25, 50/50, 25/75, and then 100% of the stronger enemy.
class Level {
  const Level(this.number) : assert(number >= 1 && number <= last);

  static const int _levelsPerEnemy = 4;

  /// The level with only the strongest enemy.
  static const int last = 13;

  final int number;

  /// The enemies in a wave of [count], weakest first.
  List<SlimeColor> enemies(int count) {
    final index = (number - 1) ~/ _levelsPerEnemy;
    final step = (number - 1) % _levelsPerEnemy;
    // Nearest whole enemy, with exact halves rounded up.
    final stronger = (count * step / _levelsPerEnemy).round();
    return [
      for (var i = 0; i < count; i++)
        SlimeColor.values[i < count - stronger ? index : index + 1],
    ];
  }
}
