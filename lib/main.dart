import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/idle_game.dart';
import 'game/save_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SaveStore(await SharedPreferences.getInstance());
  runApp(
    GameWidget(
      game: IdleGame(save: store.load(), store: store),
    ),
  );
}
