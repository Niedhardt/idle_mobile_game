import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/balance.dart';
import 'package:idle_mobile_game/game/model/player_level.dart';

void main() {
  test('a new player is level 1', () {
    final level = PlayerLevel.of(0);
    expect(level.level, 1);
    expect(level.experience, 0);
    expect(level.fraction, 0);
  });

  test('each level needs more experience than the last', () {
    for (var level = 2; level < 30; level++) {
      expect(
        PlayerLevel.neededFor(level),
        greaterThan(PlayerLevel.neededFor(level - 1)),
      );
    }
    expect(PlayerLevel.neededFor(1), Balance.firstLevelExperience);
  });

  test('experience carries over into the next level', () {
    final first = PlayerLevel.neededFor(1);
    expect(PlayerLevel.of(first - 1).level, 1);
    expect(PlayerLevel.of(first).level, 2);

    final level = PlayerLevel.of(first + 5);
    expect(level.level, 2);
    expect(level.experience, 5);
    expect(level.needed, PlayerLevel.neededFor(2));
  });

  test(
    'reaching the transmutationist takes the sum of the levels before it',
    () {
      var total = 0;
      for (var level = 1; level < Balance.transmutationistLevel; level++) {
        total += PlayerLevel.neededFor(level);
      }
      expect(PlayerLevel.of(total).level, Balance.transmutationistLevel);
      expect(
        PlayerLevel.of(total - 1).level,
        Balance.transmutationistLevel - 1,
      );
    },
  );
}
