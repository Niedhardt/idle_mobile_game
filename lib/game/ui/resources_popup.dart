import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../components/monster_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/game_material.dart';
import '../model/monster.dart';
import '../model/ore.dart';
import 'popup.dart';

/// The materials the player has, in the transmutationist also the orbs, and
/// in the mine the ore.
class ResourcesPopup extends StatefulWidget {
  const ResourcesPopup({
    super.key,
    required this.game,
    this.withOrbs = false,
    this.withOres = false,
    this.withBars = false,
  });

  /// Opened from the battle: materials only.
  static const String id = 'resources';

  /// Opened from the transmutationist: materials and orbs.
  static const String transmutationistId = 'transmutationist-resources';

  /// Opened from the mine: materials and ore.
  static const String mineId = 'mine-resources';

  /// Opened from the blacksmith: materials, orbs, ore and bars.
  static const String blacksmithId = 'blacksmith-resources';

  final IdleGame game;
  final bool withOrbs;
  final bool withOres;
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
        ? ResourcesPopup.blacksmithId
        : widget.withOrbs
        ? ResourcesPopup.transmutationistId
        : widget.withOres
        ? ResourcesPopup.mineId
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
        if (widget.withOrbs)
          for (final material in GameMaterial.values)
            _row(
              'orb-${material.name}',
              orbIcon(material),
              orbName(material),
              progress.transmuter.orbs[material]!,
            ),
        if (widget.withOres)
          for (final ore in Ore.values)
            _row(
              'ore-${ore.name}',
              oreIcon(ore),
              oreName(ore),
              progress.mine.ores[ore]!,
            ),
        if (widget.withBars)
          for (final ore in Ore.values)
            _row(
              'bar-${ore.name}',
              barIcon(ore),
              barName(ore),
              progress.forge.bars[ore]!,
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

/// Such as "Green gel orb".
String orbName(GameMaterial material) => '${materialNames[material]} orb';

/// The picture of an orb of [material], in its colour.
Widget orbIcon(GameMaterial material, {double pixel = 3}) => PixelArtIcon(
  switch (material.kind) {
    MonsterKind.slime => gelOrbArt,
    MonsterKind.bat => wingOrbArt,
  },
  MonsterComponent.paletteFor(material.color),
  pixel: pixel,
);

const Map<Ore, String> oreNames = {
  Ore.copper: 'Copper',
  Ore.tin: 'Tin',
  Ore.iron: 'Iron',
  Ore.silver: 'Silver',
  Ore.cobalt: 'Cobalt',
  Ore.platinum: 'Platinum',
  Ore.titanium: 'Titanium',
  Ore.mithril: 'Mithril',
};

/// Such as "Copper ore".
String oreName(Ore ore) => '${oreNames[ore]} ore';

/// The colours of [ore], for [oreArt]: the ore itself and its shine, in
/// grey rock.
Map<String, Color> orePalette(Ore ore) {
  final (body, shine) = switch (ore) {
    Ore.copper => (0xFFD9824A, 0xFFF4B987),
    Ore.tin => (0xFFAEB7C0, 0xFFE6ECF0),
    Ore.iron => (0xFFA0624A, 0xFFD39A80),
    Ore.silver => (0xFFD5DBE5, 0xFFFFFFFF),
    Ore.cobalt => (0xFF3F66C8, 0xFF93B2F4),
    Ore.platinum => (0xFFE1D8BE, 0xFFFFFAEA),
    Ore.titanium => (0xFF8C86B4, 0xFFC9C4EA),
    Ore.mithril => (0xFF4FD0C0, 0xFFC8FFF6),
  };
  return {
    'o': ink,
    's': const Color(0xFF9A8E84),
    't': const Color(0xFF7A6E66),
    'b': Color(body),
    'l': Color(shine),
  };
}

/// The picture of [ore].
Widget oreIcon(Ore ore, {double pixel = 3}) =>
    PixelArtIcon(oreArt, orePalette(ore), pixel: pixel);

/// Such as "Copper bar".
String barName(Ore ore) => '${oreNames[ore]} bar';

/// The picture of a bar of [ore].
Widget barIcon(Ore ore, {double pixel = 3}) =>
    PixelArtIcon(barArt, orePalette(ore), pixel: pixel);
