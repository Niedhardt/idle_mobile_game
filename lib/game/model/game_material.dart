import 'monster.dart';
import 'slime_color.dart';

/// What monsters drop for the transmutationist. Each kind of monster drops its
/// own material: gel from slimes and wings from bats.
///
/// The order matters: it is the order in which orbs unlock and in which
/// prices move, from green gel to purple gel and then green to purple wing.
/// A new kind of monster adds its materials at the end.
enum GameMaterial {
  greenGel(MonsterKind.slime, SlimeColor.green),
  blueGel(MonsterKind.slime, SlimeColor.blue),
  redGel(MonsterKind.slime, SlimeColor.red),
  purpleGel(MonsterKind.slime, SlimeColor.purple),
  greenWing(MonsterKind.bat, SlimeColor.green),
  blueWing(MonsterKind.bat, SlimeColor.blue),
  redWing(MonsterKind.bat, SlimeColor.red),
  purpleWing(MonsterKind.bat, SlimeColor.purple);

  const GameMaterial(this.kind, this.color);

  /// The kind of monster that drops it.
  final MonsterKind kind;

  /// Its colour, which also says how strong it is, from green to purple.
  final SlimeColor color;
}
