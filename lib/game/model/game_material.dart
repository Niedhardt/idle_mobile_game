import 'slime_color.dart';

/// What monsters drop for the blacksmith. Each kind of monster drops its
/// own material, such as gel from slimes.
enum GameMaterial {
  greenGel(SlimeColor.green),
  blueGel(SlimeColor.blue),
  redGel(SlimeColor.red),
  purpleGel(SlimeColor.purple);

  const GameMaterial(this.color);

  /// Its colour, which also says how strong it is, from green to purple.
  final SlimeColor color;
}
