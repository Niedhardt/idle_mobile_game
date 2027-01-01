import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

/// Root of the game. Shows a placeholder until there is gameplay.
class IdleGame extends FlameGame {
  late final TextComponent _title;

  @override
  Color backgroundColor() => const Color(0xFF1B1B2F);

  @override
  Future<void> onLoad() async {
    _title = TextComponent(
      text: 'Idle Mobile Game',
      anchor: Anchor.center,
      position: size / 2,
    );
    await add(_title);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // The first resize happens before onLoad has created the title.
    if (isLoaded) {
      _title.position = size / 2;
    }
  }
}
