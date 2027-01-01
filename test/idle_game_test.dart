import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/idle_game.dart';

void main() {
  testWidgets('title is centred and stays centred after a resize', (
    tester,
  ) async {
    final game = IdleGame();
    await tester.pumpWidget(GameWidget(game: game));
    await tester.pump();
    await tester.pump();

    final title = game.children.whereType<TextComponent>().single;
    expect(title.text, 'Idle Mobile Game');
    expect(title.position, game.size / 2);

    game.onGameResize(Vector2(300, 600));
    expect(title.position, Vector2(150, 300));
  });
}
