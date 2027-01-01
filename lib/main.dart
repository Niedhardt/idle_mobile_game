import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import 'game/idle_game.dart';

void main() {
  runApp(GameWidget(game: IdleGame()));
}
