import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../components/slime_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/slime_color.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// What the game earned while it was closed.
class WelcomeBackPopup extends StatelessWidget {
  const WelcomeBackPopup({super.key, required this.game});

  static const String id = 'welcome-back';

  final IdleGame game;

  void _close() => game.overlays.remove(id);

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
        for (final color in SlimeColor.values)
          if (report.gels[color]! > 0)
            row(
              'gel-${color.name}',
              PixelArtIcon(gelArt, SlimeComponent.paletteFor(color)),
              gelNames[color]!,
              '+${formatAmount(report.gels[color]!)}',
            ),
        for (final color in SlimeColor.values)
          if (report.bars[color]! > 0)
            row(
              'bar-${color.name}',
              PixelArtIcon(barArt, SlimeComponent.paletteFor(color)),
              barNames[color]!,
              '+${formatAmount(report.bars[color]!)}',
            ),
      ],
    );
  }
}
