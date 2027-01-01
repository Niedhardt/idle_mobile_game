import '../balance.dart';

/// Something new that opens at a player level, such as the transmutationist.
/// In the order they open.
enum Unlock {
  transmutationist(Balance.transmutationistLevel),
  mine(Balance.mineLevel);

  const Unlock(this.playerLevel);

  /// The player level it opens at.
  final int playerLevel;

  /// What opened on the way from the player level [before] up to [after].
  static List<Unlock> between(int before, int after) => [
    for (final unlock in values)
      if (unlock.playerLevel > before && unlock.playerLevel <= after) unlock,
  ];
}
