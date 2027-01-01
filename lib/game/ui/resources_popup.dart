import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../components/monster_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/game_material.dart';
import '../model/monster.dart';
import '../model/slime_color.dart';
import 'popup.dart';

/// The materials the player has, and in the transmutationist also the bars.
class ResourcesPopup extends StatefulWidget {
  const ResourcesPopup({super.key, required this.game, this.withBars = false});

  /// Opened from the battle: materials only.
  static const String id = 'resources';

  /// Opened from the transmutationist: materials and bars.
  static const String transmutationistId = 'transmutationist-resources';

  final IdleGame game;
  final bool withBars;

  @override
  State<ResourcesPopup> createState() => _ResourcesPopupState();
}

class _ResourcesPopupState extends State<ResourcesPopup>
    with Refreshing<ResourcesPopup> {
  @override
  Widget build(BuildContext context) {
    final progress = widget.game.progress;
    final id = widget.withBars
        ? ResourcesPopup.transmutationistId
        : ResourcesPopup.id;
    return Popup(
      id: id,
      title: 'Resources',
      onClose: () => widget.game.overlays.remove(id),
      children: [
        for (final material in GameMaterial.values)
          _row(
            'material-${material.name}',
            materialIcon(material),
            materialNames[material]!,
            progress.materials[material]!,
          ),
        if (widget.withBars)
          for (final color in SlimeColor.values)
            _row(
              'bar-${color.name}',
              PixelArtIcon(barArt, MonsterComponent.paletteFor(color)),
              barNames[color]!,
              progress.transmuter.bars[color]!,
            ),
      ],
    );
  }

  Widget _row(String key, Widget icon, String name, int amount) {
    return PopupRow(
      child: Row(
        children: [
          SizedBox(width: 30, height: 24, child: Center(child: icon)),
          const SizedBox(width: 8),
          Expanded(
            child: FitText(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 6),
          FitText(
            key: ValueKey(key),
            formatAmount(amount),
            alignment: Alignment.centerRight,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

const Map<GameMaterial, String> materialNames = {
  GameMaterial.greenGel: 'Green gel',
  GameMaterial.blueGel: 'Blue gel',
  GameMaterial.redGel: 'Red gel',
  GameMaterial.purpleGel: 'Purple gel',
  GameMaterial.greenWing: 'Green wing',
  GameMaterial.blueWing: 'Blue wing',
  GameMaterial.redWing: 'Red wing',
  GameMaterial.purpleWing: 'Purple wing',
};

/// The picture of [material], in its colour.
Widget materialIcon(GameMaterial material, {double pixel = 3}) => PixelArtIcon(
  switch (material.kind) {
    MonsterKind.slime => gelArt,
    MonsterKind.bat => wingArt,
  },
  MonsterComponent.paletteFor(material.color),
  pixel: pixel,
);

const Map<SlimeColor, String> barNames = {
  SlimeColor.green: 'Green bar',
  SlimeColor.blue: 'Blue bar',
  SlimeColor.red: 'Red bar',
  SlimeColor.purple: 'Purple bar',
};
