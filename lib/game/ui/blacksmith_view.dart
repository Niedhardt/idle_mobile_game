import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../components/pixel_art.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/forge.dart';
import '../model/ore.dart';
import '../model/progress.dart';
import '../model/upgrade.dart';
import 'popup.dart';
import 'resources_popup.dart';
import 'upgrade_row.dart';

/// The blacksmith, by the mine's entrance. It fills the screen over the mine,
/// and the battle keeps running behind it.
class BlacksmithView extends StatefulWidget {
  const BlacksmithView({super.key, required this.game});

  static const String id = 'blacksmith';

  final IdleGame game;

  @override
  State<BlacksmithView> createState() => _BlacksmithViewState();
}

enum BlacksmithTab { smelting, tools, gear }

class _BlacksmithViewState extends State<BlacksmithView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  BlacksmithTab _tab = BlacksmithTab.smelting;

  /// Texts rising from the forge, such as a finished bar.
  final List<(String, Color, double)> _rising = [];

  /// How long ago the forge was tapped, for a small flare.
  double _sinceTap = 1;

  Forge get _forge => widget.game.progress.forge;
  Progress get _progress => widget.game.progress;

  @override
  void initState() {
    super.initState();
    _forge.onBarDone = (bar) =>
        _rising.add(('+1 ${barName(bar)}', orePalette(bar)['l']!, 0));
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      setState(() {
        _time += dt;
        _sinceTap += dt;
        for (var i = 0; i < _rising.length; i++) {
          final (text, color, age) = _rising[i];
          _rising[i] = (text, color, age + dt);
        }
        _rising.removeWhere((text) => text.$3 > 1.4);
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _forge.onBarDone = null;
    super.dispose();
  }

  void _close() => widget.game.overlays.remove(BlacksmithView.id);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(color: ink, fontSize: 14),
        child: ColoredBox(
          color: ink,
          // The same 360 x 640 as the battle, scaled to fit the screen.
          child: SizedBox.expand(
            child: FittedBox(
              child: SizedBox(
                width: 360,
                height: 640,
                child: ColoredBox(
                  color: paper,
                  child: Column(
                    children: [
                      _topBar(),
                      SizedBox(
                        height: _ScenePainter.height,
                        child: GestureDetector(
                          key: const ValueKey('forge'),
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (_) {
                            _forge.help();
                            _sinceTap = 0;
                          },
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _ScenePainter(
                              time: _time,
                              smelting: _soonestForge != null,
                              bar: _forge.selected,
                              sinceTap: _sinceTap,
                              rising: _rising,
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: _content()),
                      _tabs(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            PixelButton(
              key: const ValueKey('blacksmith-back'),
              label: 'Back',
              width: 64,
              onTap: _close,
            ),
            const Expanded(
              child: FitText(
                'Blacksmith',
                alignment: Alignment.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            PixelIconButton(
              key: const ValueKey('blacksmith-resources'),
              art: barArt,
              palette: orePalette(Ore.copper),
              width: 64,
              height: 32,
              onTap: () =>
                  widget.game.overlays.add(ResourcesPopup.blacksmithId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    return switch (_tab) {
      BlacksmithTab.smelting => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        children: [_forgeStatus(), for (final bar in Ore.values) _barRow(bar)],
      ),
      BlacksmithTab.tools => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const SectionHeading('Forge'),
          _smithingRow(SmithingUpgrade.smeltingSpeed),
          _smithingRow(SmithingUpgrade.forges),
          const SectionHeading('Tools for the miners'),
          _smithingRow(SmithingUpgrade.pickaxe),
          _smithingRow(SmithingUpgrade.lantern),
        ],
      ),
      BlacksmithTab.gear => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const SectionHeading('Hero gear'),
          _smithingRow(SmithingUpgrade.weapon),
          _smithingRow(SmithingUpgrade.armour),
        ],
      ),
    };
  }

  Widget _smithingRow(SmithingUpgrade upgrade) {
    final level = _progress.smithingLevelOf(upgrade);
    final cost = _progress.smithingCostOf(upgrade);
    return UpgradeRow(
      buttonKey: 'buy-smithing-${upgrade.name}',
      name: smithingUpgradeNames[upgrade]!,
      level: level,
      now: formatSmithingValue(upgrade, level),
      next: cost == null ? null : formatSmithingValue(upgrade, level + 1),
      cost: cost,
      canPay: cost != null && _progress.canPay(cost),
      onBuy: () => setState(() {
        _progress.buySmithing(upgrade);
        widget.game.applyProgress();
      }),
    );
  }

  /// The forge whose bar is done first, or null when none is smelting.
  int? get _soonestForge {
    int? soonest;
    for (var i = 0; i < _forge.forgeCount; i++) {
      if (_forge.isSmelting(i) &&
          (soonest == null ||
              _forge.secondsLeft(i)! < _forge.secondsLeft(soonest)!)) {
        soonest = i;
      }
    }
    return soonest;
  }

  Widget _forgeStatus() {
    final bar = _forge.selected;
    final soonest = _soonestForge;
    final String status;
    if (bar == null) {
      status = 'Pick a bar to make';
    } else if (soonest != null) {
      status =
          '${barName(bar)}  ·  ${formatTime(_forge.secondsLeft(soonest)!)} left';
    } else {
      final stats = Balance.bars[bar]!;
      final orb = Forge.orbFor(bar);
      status =
          'Waiting  ·  ${_forge.ores[bar]} / ${stats.ore} ore, '
          '${_forge.orbs[orb]} / 1 orb';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(
            key: const ValueKey('forge-status'),
            status,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (var i = 0; i < _forge.forgeCount; i++)
            Container(
              height: _forge.forgeCount == 1 ? 12 : 8,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF9A8878),
                border: Border.all(color: ink, width: 2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _forge.fractionOf(i).clamp(0, 1),
                child: const ColoredBox(color: Color(0xFFF29A3A)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _barRow(Ore bar) {
    final stats = Balance.bars[bar]!;
    final unlocked = _forge.isUnlocked(bar);
    final selected = _forge.selected == bar;
    return PopupRow(
      child: Row(
        children: [
          SizedBox(width: 30, child: Center(child: barIcon(bar))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '${barName(bar)}  ·  ${_forge.bars[bar]}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  unlocked
                      ? '${stats.ore} ${oreNames[bar]!.toLowerCase()} ore, '
                            '1 ${orbName(Forge.orbFor(bar)).toLowerCase()}'
                            '  ·  ${formatTime(stats.seconds)}'
                      : 'Unlocks when the mine reaches '
                            '${oreNames[bar]!.toLowerCase()}',
                  style: const TextStyle(color: softInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // The bar being made can be stopped, to keep its ore for the mine.
          PixelButton(
            key: ValueKey('smelt-${bar.name}'),
            label: !unlocked
                ? 'Locked'
                : selected
                ? 'Stop'
                : 'Smelt',
            width: 72,
            highlighted: selected,
            onTap: !unlocked
                ? null
                : () => setState(
                    () => selected ? _forge.stop() : _forge.select(bar),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(BlacksmithTab tab, PixelArt art, String key) => PixelIconButton(
      key: ValueKey(key),
      art: art,
      selected: _tab == tab,
      width: 64,
      onTap: () => setState(() => _tab = tab),
    );
    return Container(
      height: 50,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE2D3B0), width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          tab(BlacksmithTab.smelting, smeltingIconArt, 'tab-smelting'),
          tab(BlacksmithTab.tools, hammerIconArt, 'tab-tools'),
          tab(BlacksmithTab.gear, pawIconArt, 'tab-gear'),
        ],
      ),
    );
  }
}

const Map<SmithingUpgrade, String> smithingUpgradeNames = {
  SmithingUpgrade.smeltingSpeed: 'Smelting speed',
  SmithingUpgrade.forges: 'Forges',
  SmithingUpgrade.pickaxe: 'Pickaxe',
  SmithingUpgrade.lantern: 'Lanterns',
  SmithingUpgrade.weapon: 'Sword',
  SmithingUpgrade.armour: 'Armour',
};

String formatSmithingValue(SmithingUpgrade upgrade, int level) {
  final value = Progress.smithingValueAt(upgrade, level);
  return switch (upgrade) {
    SmithingUpgrade.forges => '${value.round()}',
    // Lantern N lights the way to ore N + 1.
    SmithingUpgrade.lantern =>
      level == 0
          ? 'To copper'
          : 'To ${oreNames[Ore.values[level]]!.toLowerCase()}',
    SmithingUpgrade.smeltingSpeed ||
    SmithingUpgrade.pickaxe => 'x${value.toStringAsFixed(2)}',
    SmithingUpgrade.weapon => '+${((value - 1) * 100).round()}% damage',
    SmithingUpgrade.armour => '+${((value - 1) * 100).round()}% health',
  };
}

/// The smithy: stone walls, the forge with its fire, the anvil, and the
/// blacksmith cat in a leather apron.
class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.time,
    required this.smelting,
    required this.bar,
    required this.sinceTap,
    required this.rising,
  });

  static const double height = 230;
  static const double _floor = 196;

  final double time;
  final bool smelting;
  final Ore? bar;
  final double sinceTap;
  final List<(String, Color, double)> rising;

  static const Map<String, Color> _furnacePalette = {
    'o': ink,
    's': Color(0xFF9A8E84),
    't': Color(0xFF7A6E66),
    'k': Color(0xFF3A2E28),
    'r': Color(0xFFC2402A),
    'f': Color(0xFFF29A3A),
    'y': Color(0xFFFFD75A),
  };

  /// The forge without fire, when nothing is smelting.
  static const Map<String, Color> _coldPalette = {
    'o': ink,
    's': Color(0xFF9A8E84),
    't': Color(0xFF7A6E66),
    'k': Color(0xFF3A2E28),
    'r': Color(0xFF4A3C34),
    'f': Color(0xFF4A3C34),
    'y': Color(0xFF5A4A40),
  };

  /// A dark brown cat in a leather apron.
  static const Map<String, Color> _catPalette = {
    'o': ink,
    'f': Color(0xFF8A6A58),
    'd': Color(0xFF6E5244),
    'w': Color(0xFFB08A60),
    'p': Color(0xFFFF8FA0),
    'e': ink,
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': ink,
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, _floor),
      Paint()..color = const Color(0xFF8A7A70),
    );
    final mortar = Paint()..color = const Color(0xFF7A6A60);
    for (var row = 0; row * 20.0 < _floor; row++) {
      final y = row * 20.0;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), mortar);
      for (var x = row.isEven ? 0.0 : 20.0; x < size.width; x += 40) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 20), mortar);
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _floor, size.width, size.height - _floor),
      Paint()..color = const Color(0xFF5E4C40),
    );

    // The forge, glowing while it smelts, and flaring when tapped.
    const pixel = 5.0;
    final forgeAt = Offset(30, _floor - furnaceArt.height * pixel + 4);
    if (smelting) {
      final flare = max(0.0, 0.2 - sinceTap) * 2;
      canvas.drawCircle(
        forgeAt + const Offset(55, 75),
        70 + flare * 40,
        Paint()
          ..color = const Color(
            0xFFF29A3A,
          ).withValues(alpha: 0.25 + 0.08 * sin(time * 6) + flare)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
      );
    }
    _drawArt(
      canvas,
      furnaceArt,
      smelting ? _furnacePalette : _coldPalette,
      pixel,
      forgeAt,
    );

    // The anvil, with the bar being made on it.
    final outline = Paint()..color = ink;
    final iron = Paint()..color = const Color(0xFF5A5E6A);
    canvas
      ..drawRect(Rect.fromLTWH(170, _floor - 44, 80, 18), outline)
      ..drawRect(Rect.fromLTWH(173, _floor - 41, 74, 12), iron)
      ..drawRect(Rect.fromLTWH(196, _floor - 28, 30, 28), outline)
      ..drawRect(Rect.fromLTWH(199, _floor - 26, 24, 26), iron);
    final bar = this.bar;
    if (bar != null && smelting) {
      _drawArt(
        canvas,
        barArt,
        orePalette(bar),
        3,
        Offset(196, _floor - 44 - barArt.height * 3),
      );
    }

    // The blacksmith, with a hammer that strikes while it smelts.
    const catPixel = 3.0;
    final cat = Offset(262, _floor - characterArt.height * catPixel + 4);
    final blinking = time % 3.9 < 0.15;
    _drawArt(
      canvas,
      blinking ? characterBlinkArt : characterArt,
      _catPalette,
      catPixel,
      cat,
    );
    final swing = smelting ? max(0.0, sin(time * 5)) : 0.3;
    canvas
      ..save()
      ..translate(cat.dx + 6, cat.dy + 34)
      ..rotate(-0.4 - swing * 1.1);
    canvas
      ..drawRect(const Rect.fromLTWH(-3, -40, 6, 40), outline)
      ..drawRect(
        const Rect.fromLTWH(-1, -38, 2, 36),
        Paint()..color = const Color(0xFF8E6A55),
      )
      ..drawRect(const Rect.fromLTWH(-12, -50, 24, 14), outline)
      ..drawRect(const Rect.fromLTWH(-10, -48, 20, 10), iron);
    canvas.restore();

    for (final (text, color, age) in rising) {
      final t = age / 1.4;
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color.withValues(alpha: 1 - t * t),
            fontSize: 18,
            fontWeight: FontWeight.bold,
            shadows: const [Shadow(color: ink, blurRadius: 2)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(210 - painter.width / 2, 70 - t * 50));
    }
  }

  static void _drawArt(
    Canvas canvas,
    PixelArt art,
    Map<String, Color> palette,
    double pixel,
    Offset at,
  ) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    art.render(canvas, pixel, palette);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}
