import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../components/pixel_art.dart';
import '../components/monster_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/game_material.dart';
import '../model/progress.dart';
import '../model/slime_color.dart';
import '../model/smelter.dart';
import '../model/upgrade.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// The blacksmith's view. It fills the screen, and the battle keeps running
/// behind it.
class BlacksmithView extends StatefulWidget {
  const BlacksmithView({super.key, required this.game});

  static const String id = 'blacksmith';

  final IdleGame game;

  @override
  State<BlacksmithView> createState() => _BlacksmithViewState();
}

enum BlacksmithTab { smelting, blacksmithUpgrades, heroUpgrades }

class _BlacksmithViewState extends State<BlacksmithView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Seconds since the view opened, for the animations.
  double _time = 0;
  BlacksmithTab _tab = BlacksmithTab.smelting;

  /// Texts rising from the furnace, such as a finished bar.
  final List<_Rising> _rising = [];

  /// How long ago the furnace was tapped, for a small bounce.
  double _sinceTap = 1;

  Smelter get _smelter => widget.game.progress.smelter;

  @override
  void initState() {
    super.initState();
    _smelter.onBarDone = (color) => _rising.add(
      _Rising(
        '+1 ${barNames[color]}',
        MonsterComponent.paletteFor(color)['o']!,
      ),
    );
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      setState(() {
        _time += dt;
        _sinceTap += dt;
        for (final text in _rising) {
          text.age += dt;
        }
        _rising.removeWhere((text) => text.age > _Rising.seconds);
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _smelter.onBarDone = null;
    super.dispose();
  }

  void _close() => widget.game.overlays.remove(BlacksmithView.id);

  void _tapFurnace() {
    _smelter.help();
    _sinceTap = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(color: ink, fontSize: 14),
        child: ColoredBox(
          color: ink,
          // The same 360 x 640 as the battle, scaled to fit the screen. The
          // box must fill the screen, or the view is not scaled.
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
                      _scene(),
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
              palette: MonsterComponent.paletteFor(SlimeColor.green),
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

  Widget _scene() {
    return SizedBox(
      height: _ScenePainter.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ScenePainter(
                time: _time,
                smelting: _soonestFurnace != null,
                sinceTap: _sinceTap,
                rising: _rising,
              ),
            ),
          ),
          Positioned.fromRect(
            rect: _ScenePainter.furnace,
            child: GestureDetector(
              key: const ValueKey('furnace'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _tapFurnace(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return switch (_tab) {
      BlacksmithTab.smelting => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        children: [
          _furnaceStatus(),
          for (final color in SlimeColor.values) _barRow(color),
        ],
      ),
      BlacksmithTab.blacksmithUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const _Heading('Blacksmith upgrades'),
          for (final upgrade in BlacksmithUpgrade.values)
            _blacksmithRow(upgrade),
        ],
      ),
      BlacksmithTab.heroUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const _Heading('Hero upgrades'),
          for (final upgrade in HeroUpgrade.values) _heroRow(upgrade),
        ],
      ),
    };
  }

  Widget _blacksmithRow(BlacksmithUpgrade upgrade) {
    final progress = widget.game.progress;
    final level = progress.blacksmithLevelOf(upgrade);
    final cost = progress.blacksmithCostOf(upgrade);
    return _UpgradeRow(
      buttonKey: 'buy-blacksmith-${upgrade.name}',
      name: blacksmithUpgradeNames[upgrade]!,
      level: level,
      now: formatBlacksmithValue(upgrade, level),
      next: cost == null ? null : formatBlacksmithValue(upgrade, level + 1),
      cost: cost,
      canPay: cost != null && progress.canPay(cost),
      onBuy: () => setState(() => progress.buyBlacksmith(upgrade)),
    );
  }

  Widget _heroRow(HeroUpgrade upgrade) {
    final progress = widget.game.progress;
    final level = progress.heroLevelOf(upgrade);
    final cost = progress.heroCostOf(upgrade);
    String value(int level) =>
        formatHeroValue(upgrade, Progress.heroValueAt(upgrade, level));
    return _UpgradeRow(
      buttonKey: 'buy-hero-${upgrade.name}',
      name: heroUpgradeNames[upgrade]!,
      level: level,
      now: value(level),
      next: cost == null ? null : value(level + 1),
      cost: cost,
      canPay: cost != null && progress.canPay(cost),
      onBuy: () => setState(() => widget.game.buyHero(upgrade)),
    );
  }

  /// The furnace whose bar is done first, or null when none is smelting.
  int? get _soonestFurnace {
    int? soonest;
    for (var i = 0; i < _smelter.furnaceCount; i++) {
      if (_smelter.isSmelting(i) &&
          (soonest == null ||
              _smelter.secondsLeft(i)! < _smelter.secondsLeft(soonest)!)) {
        soonest = i;
      }
    }
    return soonest;
  }

  Widget _furnaceStatus() {
    final color = _smelter.selected;
    final soonest = _soonestFurnace;
    final String status;
    if (color == null) {
      status = 'Pick a bar to smelt';
    } else if (soonest != null) {
      status =
          '${barNames[color]}  ·  '
          '${formatTime(_smelter.secondsLeft(soonest)!)} left';
    } else {
      // The first material that is missing.
      final missing = Balance.bars[color]!.materials.entries.firstWhere(
        (cost) => _smelter.materials[cost.key]! < cost.value,
        orElse: () => Balance.bars[color]!.materials.entries.first,
      );
      status =
          'Waiting for ${materialNames[missing.key]!.toLowerCase()}  ·  '
          '${_smelter.materials[missing.key]} / ${missing.value}';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(
            key: const ValueKey('furnace-status'),
            status,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          // One bar for each furnace, thinner when there are several.
          for (var i = 0; i < _smelter.furnaceCount; i++)
            Container(
              height: _smelter.furnaceCount == 1 ? 12 : 8,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF9A8878),
                border: Border.all(color: ink, width: 2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _smelter.fractionOf(i).clamp(0, 1),
                child: const ColoredBox(color: Color(0xFFF28A2E)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _barRow(SlimeColor color) {
    final stats = Balance.bars[color]!;
    final unlocked = _smelter.isUnlocked(color);
    final selected = _smelter.selected == color;
    return PopupRow(
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Center(
              child: PixelArtIcon(barArt, MonsterComponent.paletteFor(color)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '${barNames[color]}  ·  ${_smelter.bars[color]}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  unlocked
                      ? '${materialsText(stats.materials)}'
                            '  ·  ${formatTime(stats.seconds)}'
                      : 'Unlocks with an upgrade',
                  style: const TextStyle(color: softInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey('smelt-${color.name}'),
            label: !unlocked
                ? 'Locked'
                : selected
                ? 'Smelting'
                : 'Smelt',
            width: 84,
            highlighted: selected,
            onTap: unlocked && !selected
                ? () => setState(() => _smelter.select(color))
                : null,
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
          tab(
            BlacksmithTab.blacksmithUpgrades,
            hammerIconArt,
            'tab-blacksmith',
          ),
          tab(BlacksmithTab.heroUpgrades, pawIconArt, 'tab-hero'),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: FitText(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// An upgrade paid with materials or bars: its level, what it gives now and
/// next, and a button showing the price.
class _UpgradeRow extends StatelessWidget {
  const _UpgradeRow({
    required this.buttonKey,
    required this.name,
    required this.level,
    required this.now,
    required this.next,
    required this.cost,
    required this.canPay,
    required this.onBuy,
  });

  final String buttonKey;
  final String name;
  final int level;
  final String now;

  /// Null at the highest level.
  final String? next;
  final Cost? cost;
  final bool canPay;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final cost = this.cost;
    return PopupRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '$name  ·  Lv $level',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  next == null ? now : '$now  »  $next',
                  style: const TextStyle(color: softInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey(buttonKey),
            label: cost == null ? 'Max' : formatAmount(cost.amount),
            icon: cost == null
                ? null
                : switch (cost.resource) {
                    Resource.material => materialIcon(cost.material!, pixel: 2),
                    Resource.bar => PixelArtIcon(
                      barArt,
                      MonsterComponent.paletteFor(cost.color),
                      pixel: 2,
                    ),
                  },
            width: 84,
            onTap: canPay ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

/// Such as "30 blue gel + 5 green wing".
String materialsText(Map<GameMaterial, int> materials) => [
  for (final MapEntry(key: material, value: amount) in materials.entries)
    '$amount ${materialNames[material]!.toLowerCase()}',
].join(' + ');

const Map<BlacksmithUpgrade, String> blacksmithUpgradeNames = {
  BlacksmithUpgrade.smeltingSpeed: 'Smelting speed',
  BlacksmithUpgrade.nextBar: 'Next bar',
  BlacksmithUpgrade.furnaces: 'Furnaces',
};

const Map<HeroUpgrade, String> heroUpgradeNames = {
  HeroUpgrade.damage: 'Damage',
  HeroUpgrade.health: 'Health',
  HeroUpgrade.gold: 'More gold',
  HeroUpgrade.materials: 'More materials',
  HeroUpgrade.fingerDamage: 'Finger damage',
  HeroUpgrade.fingerSize: 'Finger size',
};

String formatBlacksmithValue(BlacksmithUpgrade upgrade, int level) =>
    switch (upgrade) {
      BlacksmithUpgrade.smeltingSpeed =>
        'x${Progress.smeltingSpeedAt(level).toStringAsFixed(1)}',
      // The newest colour of bar that can be smelted.
      BlacksmithUpgrade.nextBar => barNames[SlimeColor.values[level]]!,
      BlacksmithUpgrade.furnaces => '${Balance.startingFurnaces + level}',
    };

String formatHeroValue(HeroUpgrade upgrade, double value) => switch (upgrade) {
  HeroUpgrade.fingerDamage => '${(value * 100).round()}%',
  HeroUpgrade.fingerSize => formatAmount(value),
  _ => '+${((value - 1) * 100).round()}%',
};

class _Rising {
  _Rising(this.text, this.color);

  static const double seconds = 1.4;

  final String text;
  final Color color;
  double age = 0;
}

/// The forge: a brick wall, the furnace, an anvil and the blacksmith cat.
class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.time,
    required this.smelting,
    required this.sinceTap,
    required this.rising,
  });

  static const double height = 230;
  static const double _floor = 196;
  static const double _furnacePixel = 5;

  /// Where the furnace is drawn, and can be tapped.
  static final Rect furnace = Rect.fromLTWH(
    28,
    _floor + 8 - furnaceArt.height * _furnacePixel,
    furnaceArt.width * _furnacePixel,
    furnaceArt.height * _furnacePixel,
  );

  final double time;
  final bool smelting;
  final double sinceTap;
  final List<_Rising> rising;

  static const Color _wall = Color(0xFFC69C7E);
  static const Color _mortar = Color(0xFFAE8266);
  static const Color _floorColor = Color(0xFF8E6A55);
  static const Color _plank = Color(0xFF7A5846);

  static const Map<String, Color> _stone = {
    'o': ink,
    's': Color(0xFFA89C94),
    't': Color(0xFF8A7E78),
    'k': Color(0xFF3A2A26),
  };

  /// A grey townsperson cat, so it is not mistaken for the hero.
  static const Map<String, Color> _catPalette = {
    'o': ink,
    'f': Color(0xFFC9C1BA),
    'd': Color(0xFF9C928A),
    'w': Color(0xFFFFF6E6),
    'p': Color(0xFFFF8FA0),
    'e': ink,
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': ink,
  };

  static const Map<String, Color> _anvilPalette = {'o': Color(0xFF5E5A62)};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _background(canvas, size);

    // The furnace bounces a little when tapped.
    final squash = max(0.0, 0.12 - sinceTap) * 0.4;
    canvas
      ..save()
      ..translate(furnace.left, furnace.bottom)
      ..scale(1 + squash, 1 - squash)
      ..translate(0, -furnace.height);
    furnaceArt.render(canvas, _furnacePixel, {..._stone, ..._fire()});
    canvas.restore();
    if (smelting) {
      final glow = 0.22 + 0.06 * sin(time * 9);
      canvas.drawCircle(
        furnace.topLeft + const Offset(55, 68),
        60,
        Paint()
          ..color = const Color(0xFFFFA040).withValues(alpha: glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
      );
    }

    _drawArt(
      canvas,
      blacksmithIconArt,
      _anvilPalette,
      4,
      const Offset(160, 160),
    );

    // Blinks for a moment every few seconds.
    final blinking = time % 3.7 < 0.15;
    _drawArt(
      canvas,
      blinking ? characterBlinkArt : characterArt,
      _catPalette,
      4,
      Offset(224, _floor + 6 - characterArt.height * 4),
    );

    for (final text in rising) {
      final t = text.age / _Rising.seconds;
      final painter = TextPainter(
        text: TextSpan(
          text: text.text,
          style: TextStyle(
            color: text.color.withValues(alpha: 1 - t * t),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          furnace.center.dx - painter.width / 2 + 60,
          furnace.top + 10 - t * 50,
        ),
      );
    }
  }

  /// Bright, flickering fire while smelting, and dim embers when not.
  Map<String, Color> _fire() {
    if (!smelting) {
      return const {
        'r': Color(0xFF5A2E26),
        'f': Color(0xFF6E3A2A),
        'y': Color(0xFF83452E),
      };
    }
    final flicker = (time * 7).floor().isEven;
    return {
      'r': const Color(0xFFC2402A),
      'f': flicker ? const Color(0xFFF28A2E) : const Color(0xFFFFB13A),
      'y': flicker ? const Color(0xFFFFD75A) : const Color(0xFFFFE89A),
    };
  }

  static void _background(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, _floor),
      Paint()..color = _wall,
    );
    final mortar = Paint()..color = _mortar;
    const brick = 16.0;
    for (var row = 0; row * brick < _floor; row++) {
      final y = row * brick;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), mortar);
      for (var x = row.isEven ? 0.0 : brick; x < size.width; x += brick * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, brick), mortar);
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _floor, size.width, size.height - _floor),
      Paint()..color = _floorColor,
    );
    final plank = Paint()..color = _plank;
    for (var y = _floor; y < size.height; y += 12) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), plank);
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
