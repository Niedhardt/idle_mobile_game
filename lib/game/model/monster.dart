import 'slime_color.dart';

/// The kinds of monster. Each kind has its own stages and drops its own
/// material.
enum MonsterKind { slime, bat }

/// Every monster, weakest first: each kind in four colours.
enum Monster {
  greenSlime(MonsterKind.slime, SlimeColor.green),
  blueSlime(MonsterKind.slime, SlimeColor.blue),
  redSlime(MonsterKind.slime, SlimeColor.red),
  purpleSlime(MonsterKind.slime, SlimeColor.purple),
  greenBat(MonsterKind.bat, SlimeColor.green),
  blueBat(MonsterKind.bat, SlimeColor.blue),
  redBat(MonsterKind.bat, SlimeColor.red),
  purpleBat(MonsterKind.bat, SlimeColor.purple);

  const Monster(this.kind, this.color);

  final MonsterKind kind;

  /// Its colour, which also says how strong it is within its kind.
  final SlimeColor color;

  /// The monster of [kind] in [color].
  static Monster of(MonsterKind kind, SlimeColor color) =>
      values.firstWhere((m) => m.kind == kind && m.color == color);
}
