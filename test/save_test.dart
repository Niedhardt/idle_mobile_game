import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/model/game_material.dart';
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

  test('a save from version 1 still loads', () {
    final save = GameSave.fromJson({
      'version': 1,
      'progress': {'gold': 9, 'gel': 4},
      'run': {'level': 3, 'highestLevel': 5, 'health': 10, 'auto': true},
    })!;
    expect(save.level, 3);
    expect(save.progress.materials[GameMaterial.greenGel], 4);
    expect(save.toJson()['version'], 12);
  });

  test('the store keeps a save on the device', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    expect(SaveStore(preferences).load(), isNull);

    final save = sample();
    await SaveStore(preferences).save(save);
    final loaded = SaveStore(preferences).load();
    expect(loaded!.toJson(), save.toJson());
  });

  test('an unreadable save starts a new game', () async {
    SharedPreferences.setMockInitialValues({'save': '{not json'});
    final preferences = await SharedPreferences.getInstance();
    expect(SaveStore(preferences).load(), isNull);
  });
}
