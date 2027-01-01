import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/idle_game.dart';
import 'game/save_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SaveStore(await SharedPreferences.getInstance());
  runApp(IdleGame.widgetFor(IdleGame(save: store.load(), store: store)));
}
