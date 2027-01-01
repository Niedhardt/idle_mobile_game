import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/model/game_save.dart';
import 'package:idle_mobile_game/game/model/progress.dart';
import 'package:idle_mobile_game/game/model/upgrade.dart';
import 'package:idle_mobile_game/game/save_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  GameSave sample() {
    final progress = Progress()..gold = 500;
    progress.buy(Upgrade.health);
    return GameSave(
      progress: progress,
      level: 4,
      highestLevel: 6,
      health: 17.5,
      auto: false,
    );
  }

  test('a save reads back the same', () {
    final save = sample();
    expect(GameSave.fromJson(save.toJson())!.toJson(), save.toJson());
  });

  test('something that is not a save is ignored', () {
    expect(GameSave.fromJson(null), isNull);
    expect(GameSave.fromJson({'version': 99}), isNull);
    expect(GameSave.fromJson({'version': 1, 'progress': {}}), isNull);
  });

  test('the store keeps a save on the device', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    expect(SaveStore(preferences).load(), isNull);

    await SaveStore(preferences).save(sample());
    final loaded = SaveStore(preferences).load();
    expect(loaded!.toJson(), sample().toJson());
  });

  test('an unreadable save starts a new game', () async {
    SharedPreferences.setMockInitialValues({'save': '{not json'});
    final preferences = await SharedPreferences.getInstance();
    expect(SaveStore(preferences).load(), isNull);
  });
}
