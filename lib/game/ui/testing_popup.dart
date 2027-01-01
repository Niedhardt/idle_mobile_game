import 'package:flutter/widgets.dart';

import '../idle_game.dart';
import '../model/mine.dart';
import 'mine_event_panel.dart';
import 'popup.dart';

/// Testing tools for the mine: starts a rich vein or any event at once.
/// Only in debug builds, opened from the testing buttons in the top bar.
class TestingPopup extends StatelessWidget {
  const TestingPopup({super.key, required this.game});

  static const String id = 'testing';

  final IdleGame game;

  void _close() => game.overlays.remove(id);

  @override
  Widget build(BuildContext context) {
    Widget row(String key, String name, VoidCallback onTap) => PopupRow(
      child: Row(
        children: [
          Expanded(
            child: FitText(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          PixelButton(
            key: ValueKey('testing-$key'),
            label: 'Start',
            width: 84,
            onTap: () {
              _close();
              onTap();
            },
          ),
        ],
      ),
    );
    final mine = game.progress.mine;
    return Popup(
      id: id,
      title: 'Testing: mine',
      onClose: _close,
      children: [
        row('vein', 'Rich vein', () {
          mine.startVein();
          game.goToMine();
        }),
        for (final event in MineEvent.values)
          row(event.name, mineEventNames[event]!, () => mine.startEvent(event)),
      ],
    );
  }
}
