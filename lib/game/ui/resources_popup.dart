import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../components/slime_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/slime_color.dart';
import 'popup.dart';

/// The gels the player has. The blacksmith will smelt them into bars.
class ResourcesPopup extends StatefulWidget {
  const ResourcesPopup({super.key, required this.game});

  static const String id = 'resources';

  final IdleGame game;

  @override
  State<ResourcesPopup> createState() => _ResourcesPopupState();
}

class _ResourcesPopupState extends State<ResourcesPopup>
    with Refreshing<ResourcesPopup> {
  @override
  Widget build(BuildContext context) {
    final gels = widget.game.progress.gels;
    return Popup(
      id: ResourcesPopup.id,
      title: 'Resources',
      onClose: () => widget.game.overlays.remove(ResourcesPopup.id),
      children: [
        for (final color in SlimeColor.values)
          PopupRow(
            child: Row(
              children: [
                PixelArtIcon(gelArt, SlimeComponent.paletteFor(color)),
                const SizedBox(width: 10),
                Expanded(
                  child: FitText(
                    gelNames[color]!,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 6),
                FitText(
                  key: ValueKey('gel-${color.name}'),
                  formatAmount(gels[color]!),
                  alignment: Alignment.centerRight,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
      ],
    );
  }
}

const Map<SlimeColor, String> gelNames = {
  SlimeColor.green: 'Green gel',
  SlimeColor.blue: 'Blue gel',
  SlimeColor.red: 'Red gel',
  SlimeColor.purple: 'Purple gel',
};
