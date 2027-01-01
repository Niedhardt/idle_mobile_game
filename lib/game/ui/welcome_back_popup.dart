import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/game_material.dart';
import '../model/ore.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// What the game earned while it was closed.
class WelcomeBackPopup extends StatelessWidget {
  const WelcomeBackPopup({super.key, required this.game});

  static const String id = 'welcome-back';

  final IdleGame game;

  void _close() => game.closeWelcomeBack();

  @override
  Widget build(BuildContext context) {
    final report = game.offlineReport;
    if (report == null) {
      return const SizedBox.shrink();
    }
    Widget row(String key, Widget? icon, String name, String value) {
      return PopupRow(
        child: Row(
          children: [
            if (icon != null) ...[
              SizedBox(width: 30, height: 24, child: Center(child: icon)),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FitText(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 6),
            FitText(
              key: ValueKey('offline-$key'),
              value,
              alignment: Alignment.centerRight,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 6),
          ],
        ),
      );
    }

    return Popup(
      id: id,
      title: 'Welcome back!',
      onClose: _close,
      footer: Center(
        child: PixelButton(
          key: const ValueKey('offline-collect'),
          label: 'Collect',
          width: 120,
          highlighted: true,
          onTap: _close,
        ),
      ),
      children: [
        row(
          'away',
          null,
          'Time away',
          '${formatDuration(report.away)}${report.capped ? ' (max)' : ''}',
        ),
        row(
          'stage',
          null,
          'Stage',
          '${report.stageBefore}  »  ${report.stageAfter}',
        ),
        row(
          'level',
          null,
          'Player level',
          '${report.levelBefore}  »  ${report.levelAfter}',
        ),
        row(
          'experience',
          null,
          'Experience',
          '+${formatAmount(report.experience)}',
        ),
        row(
          'gold',
          PixelArtIcon(coinArt, coinPalette),
          'Gold',
          '+${formatAmount(report.gold)}',
        ),
        for (final material in GameMaterial.values)
          if (report.materials[material]! > 0)
            row(
              'material-${material.name}',
              materialIcon(material),
              materialNames[material]!,
              '+${formatAmount(report.materials[material]!)}',
            ),
        for (final material in GameMaterial.values)
          if (report.orbs[material]! > 0)
            row(
              'orb-${material.name}',
              orbIcon(material),
              orbName(material),
              '+${formatAmount(report.orbs[material]!)}',
            ),
        if (report.mineEvents > 0)
          row(
            'mine-events',
            PixelArtIcon(eventIconArt, const {'o': ink}, pixel: 2),
            'Events waiting in the mine',
            '${report.mineEvents}',
          ),
        for (final ore in Ore.values)
          if (report.ores[ore]! > 0)
            row(
              'ore-${ore.name}',
              oreIcon(ore),
              oreName(ore),
              '+${formatAmount(report.ores[ore]!)}',
            ),
        for (final ore in Ore.values)
          if (report.bars[ore]! > 0)
            row(
              'bar-${ore.name}',
              barIcon(ore),
              barName(ore),
              '+${formatAmount(report.bars[ore]!)}',
            ),
      ],
    );
  }
}
