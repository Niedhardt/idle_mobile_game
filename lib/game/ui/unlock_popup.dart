import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../idle_game.dart';
import '../model/unlock.dart';
import 'mine_view.dart';
import 'transmutationist_view.dart';
import 'popup.dart';

/// Tells the player that something new opened, with a button that takes them
/// there.
class UnlockPopup extends StatelessWidget {
  const UnlockPopup({super.key, required this.game});

  static const String id = 'unlock';

  final IdleGame game;

  @override
  Widget build(BuildContext context) {
    final unlock = game.shownUnlock;
    if (unlock == null) {
      return const SizedBox.shrink();
    }
    final info = unlockInfo[unlock]!;
    return Popup(
      id: id,
      title: '${info.name} unlocked!',
      onClose: game.closeUnlock,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PixelButton(
            key: const ValueKey('unlock-later'),
            label: 'Later',
            width: 100,
            onTap: game.closeUnlock,
          ),
          const SizedBox(width: 12),
          PixelButton(
            key: const ValueKey('unlock-go'),
            label: 'Go',
            width: 100,
            highlighted: true,
            onTap: () => game.goToUnlock(info.overlay),
          ),
        ],
      ),
      children: [
        const SizedBox(height: 12),
        Center(child: PixelArtIcon(info.art, const {'o': ink}, pixel: 5)),
        const SizedBox(height: 12),
        Text(info.description, textAlign: TextAlign.center),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// How an unlock is shown, and the overlay that Go opens.
typedef UnlockInfo = ({
  String name,
  String description,
  PixelArt art,
  String overlay,
});

const Map<Unlock, UnlockInfo> unlockInfo = {
  Unlock.transmutationist: (
    name: 'Transmutationist',
    description:
        'Transmute materials into orbs, and spend the orbs on upgrades for '
        'the transmutationist and the hero.',
    art: flaskIconArt,
    overlay: TransmutationistView.id,
  ),
  Unlock.mine: (
    name: 'Mine',
    description:
        'Send miners to dig ore, even while you are away, and spend the ore '
        'on upgrades for the mine and the hero.',
    art: pickaxeIconArt,
    overlay: MineView.id,
  ),
};
