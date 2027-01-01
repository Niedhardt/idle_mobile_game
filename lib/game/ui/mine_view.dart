import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../components/pixel_art.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/mine.dart';
import '../model/ore.dart';
import '../model/progress.dart';
import '../model/upgrade.dart';
import 'blacksmith_view.dart';
import 'mine_event_panel.dart';
import 'popup.dart';
import 'resources_popup.dart';
import 'stats_popup.dart';
import 'upgrade_row.dart';

/// The mine. It fills the screen, and the battle keeps running behind it.
class MineView extends StatefulWidget {
  const MineView({super.key, required this.game});

  static const String id = 'mine';

  /// Where veins appear in the scene, which is as wide as the view, for
  /// tests.
  static const List<Offset> veinSpots = _ScenePainter.veinSpots;

  final IdleGame game;

  @override
  State<MineView> createState() => _MineViewState();
}

enum MineTab { digging, miningUpgrades, heroUpgrades }

class _MineViewState extends State<MineView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Seconds since the view opened, for the animations.
  double _time = 0;
  MineTab _tab = MineTab.digging;

  /// Texts rising from the rock face, such as a haul of ore.
  final List<_Rising> _rising = [];

  /// The event being played, or null.
  MineEvent? _event;

  Mine get _mine => widget.game.progress.mine;

  @override
  void initState() {
    super.initState();
    // Rich veins appear only while the player looks at the mine.
    _mine.watching = true;
    _mine.onHaul = (ore, amount) =>
        _rising.add(_Rising('+$amount ${oreName(ore)}', orePalette(ore)['b']!));
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      setState(() {
        _time += dt;
        for (final text in _rising) {
          text.age += dt;
        }
        _rising.removeWhere((text) => text.age > _Rising.seconds);
        // Hauls that come up together would sit on top of each other.
        while (_rising.length > 3) {
          _rising.removeAt(0);
        }
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _mine
      ..onHaul = null
      ..watching = false;
    super.dispose();
  }

  void _close() => widget.game.overlays.remove(MineView.id);

  /// Taps on the scene break the vein, when they hit it.
  void _tapScene(Offset at) {
    final vein = _mine.vein;
    if (vein == null ||
        (at - _ScenePainter.veinSpots[vein.spot]).distance >
            _ScenePainter.veinReach) {
      return;
    }
    final ore = _mine.deepestOre;
    final amount = _mine.tapVein();
    if (amount != null) {
      _rising.add(_Rising('+$amount ${oreName(ore)}', orePalette(ore)['l']!));
    }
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
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          _topBar(),
                          SizedBox(
                            height: _ScenePainter.height,
                            child: GestureDetector(
                              key: const ValueKey('mine-scene'),
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (details) =>
                                  _tapScene(details.localPosition),
                              child: CustomPaint(
                                size: Size.infinite,
                                painter: _ScenePainter(
                                  time: _time,
                                  mine: _mine,
                                  rising: _rising,
                                ),
                              ),
                            ),
                          ),
                          if (_mine.events.isNotEmpty) _eventStrip(),
                          Expanded(child: _content()),
                          _tabs(),
                        ],
                      ),
                      if (_event case final event?)
                        Positioned.fill(
                          child: MineEventPanel(
                            key: ValueKey(event),
                            game: widget.game,
                            event: event,
                            onClose: () => setState(() => _event = null),
                          ),
                        ),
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
              key: const ValueKey('mine-back'),
              label: 'Back',
              width: 64,
              onTap: _close,
            ),
            const Expanded(
              child: FitText(
                'Mine',
                alignment: Alignment.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            // The blacksmith works by the mine's entrance.
            PixelIconButton(
              key: const ValueKey('mine-blacksmith'),
              art: blacksmithIconArt,
              width: 48,
              height: 32,
              onTap: () => widget.game.overlays.add(BlacksmithView.id),
            ),
            const SizedBox(width: 6),
            PixelIconButton(
              key: const ValueKey('mine-resources'),
              art: oreArt,
              palette: orePalette(Ore.copper),
              width: 64,
              height: 32,
              onTap: () => widget.game.overlays.add(ResourcesPopup.mineId),
            ),
          ],
        ),
      ),
    );
  }

  /// The events waiting, each a button that opens it.
  Widget _eventStrip() {
    return Container(
      height: 44,
      color: const Color(0xFFFFE9A8),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          PixelArtIcon(eventIconArt, const {'o': ink}, pixel: 2),
          const SizedBox(width: 6),
          for (final (i, event) in _mine.events.indexed) ...[
            PixelButton(
              key: ValueKey('event-$i'),
              label: mineEventNames[event]!,
              width: 98,
              highlighted: true,
              onTap: () => setState(() => _event = event),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  /// What the kitten and the mole are doing, or null when neither is here.
  String? get _helpers {
    final parts = [
      if (_mine.kittenSeconds > 0)
        'Kitten digging ${formatTime(_mine.kittenSeconds)}',
      if (_mine.moleSeconds > 0)
        'Mole: x${Balance.moleSpeed.round()} ${formatTime(_mine.moleSeconds)}',
    ];
    return parts.isEmpty ? null : parts.join('  ·  ');
  }

  Widget _content() {
    final progress = widget.game.progress;
    return switch (_tab) {
      MineTab.digging => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        children: [
          FitText(
            key: const ValueKey('mine-status'),
            '${_mine.minerCount} ${_mine.minerCount == 1 ? 'miner' : 'miners'}'
            '  ·  ${_mine.idleMiners} idle',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (_helpers case final helpers?)
            FitText(
              key: const ValueKey('mine-helpers'),
              helpers,
              style: const TextStyle(color: softInk),
            ),
          const SizedBox(height: 4),
          for (var depth = 0; depth < _mine.unlockedDepths; depth++)
            _depthRow(depth),
          if (_mine.unlockedDepths < Mine.depthCount)
            _lockedRow(_mine.unlockedDepths),
        ],
      ),
      MineTab.miningUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const SectionHeading('Mine upgrades'),
          for (final upgrade in MiningUpgrade.values)
            UpgradeRow(
              buttonKey: 'buy-mining-${upgrade.name}',
              name: miningUpgradeNames[upgrade]!,
              level: progress.miningLevelOf(upgrade),
              now: formatMiningValue(upgrade, progress.miningLevelOf(upgrade)),
              next: progress.miningCostOf(upgrade) == null
                  ? null
                  : _lanternFor(upgrade) != null
                  ? 'needs a ${oreNames[_lanternFor(upgrade)]!.toLowerCase()}'
                        ' lantern'
                  : formatMiningValue(
                      upgrade,
                      progress.miningLevelOf(upgrade) + 1,
                    ),
              cost: progress.miningCostOf(upgrade),
              canPay:
                  _lanternFor(upgrade) == null &&
                  _canPay(progress.miningCostOf(upgrade)),
              onBuy: () => setState(() => progress.buyMining(upgrade)),
            ),
        ],
      ),
      MineTab.heroUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const SectionHeading('Hero upgrades'),
          for (final upgrade in MineHeroUpgrade.values)
            UpgradeRow(
              buttonKey: 'buy-mine-hero-${upgrade.name}',
              name: mineHeroUpgradeNames[upgrade]!,
              level: progress.mineHeroLevelOf(upgrade),
              now: formatMineHeroValue(
                upgrade,
                progress.mineHeroLevelOf(upgrade),
              ),
              next: progress.mineHeroCostOf(upgrade) == null
                  ? null
                  : formatMineHeroValue(
                      upgrade,
                      progress.mineHeroLevelOf(upgrade) + 1,
                    ),
              cost: progress.mineHeroCostOf(upgrade),
              canPay: _canPay(progress.mineHeroCostOf(upgrade)),
              onBuy: () => setState(() => widget.game.buyMineHero(upgrade)),
            ),
        ],
      ),
    };
  }

  /// The lantern the next depth needs, which the blacksmith makes.
  Ore? _lanternFor(MiningUpgrade upgrade) => upgrade == MiningUpgrade.nextDepth
      ? widget.game.progress.lanternNeeded
      : null;

  bool _canPay(Price? cost) =>
      cost != null && widget.game.progress.canPay(cost);

  Widget _depthRow(int depth) {
    final ore = Mine.oreAt(depth);
    final miners = _mine.minersAt(depth);
    final left = _mine.secondsLeftAt(depth);
    return PopupRow(
      child: Row(
        children: [
          SizedBox(width: 30, child: Center(child: oreIcon(ore))),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FitText(
                  'Depth ${depth + 1}  ·  ${oreName(ore)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  key: ValueKey('depth-info-$depth'),
                  // A haul takes one miner the whole time; more share it.
                  left == null
                      ? '${Mine.haulAt(depth)} ore each '
                            '${formatTime(Mine.secondsAt(depth) / _mine.speed)}'
                            ' for one miner'
                      : '${Mine.haulAt(depth)} ore in ${formatTime(left)}',
                  style: const TextStyle(color: softInk),
                ),
                const SizedBox(height: 3),
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9A8878),
                    border: Border.all(color: ink),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _mine.diggersAt(depth) == 0
                        ? 0
                        : _mine.progressAt(depth).clamp(0, 1),
                    child: ColoredBox(color: orePalette(ore)['b']!),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey('miner-remove-$depth'),
            label: '-',
            width: 28,
            onTap: miners > 0
                ? () => setState(() => _mine.remove(depth))
                : null,
          ),
          SizedBox(
            width: 26,
            child: Text(
              key: ValueKey('miners-$depth'),
              '$miners',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          PixelButton(
            key: ValueKey('miner-add-$depth'),
            label: '+',
            width: 28,
            onTap: _mine.canAdd(depth)
                ? () => setState(() => _mine.add(depth))
                : null,
          ),
          const SizedBox(width: 4),
          PixelButton(
            key: ValueKey('miner-all-$depth'),
            label: 'All',
            width: 38,
            onTap: miners < _mine.minerCount
                ? () => setState(() => _mine.moveAllTo(depth))
                : null,
          ),
        ],
      ),
    );
  }

  Widget _lockedRow(int depth) {
    return PopupRow(
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Center(
              child: PixelArtIcon(padlockArt, const {'o': softInk}),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: FitText(
              key: const ValueKey('depth-locked'),
              'Depth ${depth + 1}  ·  Unlocks with an upgrade',
              style: const TextStyle(color: softInk),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(MineTab tab, PixelArt art, String key) => PixelIconButton(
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
          tab(MineTab.digging, pickaxeIconArt, 'tab-digging'),
          tab(MineTab.miningUpgrades, cartIconArt, 'tab-mine-upgrades'),
          tab(MineTab.heroUpgrades, pawIconArt, 'tab-mine-hero'),
        ],
      ),
    );
  }
}

const Map<MiningUpgrade, String> miningUpgradeNames = {
  MiningUpgrade.miners: 'More miners',
  MiningUpgrade.diggingSpeed: 'Digging speed',
  MiningUpgrade.nextDepth: 'Next depth',
  MiningUpgrade.richVeins: 'Rich veins',
};

const Map<MineHeroUpgrade, String> mineHeroUpgradeNames = {
  MineHeroUpgrade.attackSpeed: 'Attack speed',
  MineHeroUpgrade.criticalHits: 'Critical hits',
  MineHeroUpgrade.regeneration: 'Regeneration',
};

String formatMiningValue(MiningUpgrade upgrade, int level) => switch (upgrade) {
  MiningUpgrade.miners => '${1 + level} miners',
  MiningUpgrade.diggingSpeed =>
    'x${Progress.diggingSpeedAt(level).toStringAsFixed(2)}',
  // The deepest depth that can be mined.
  MiningUpgrade.nextDepth =>
    'Depth ${level + 1}, ${oreNames[Mine.oreAt(level)]}',
  // On average.
  MiningUpgrade.richVeins =>
    'Every ${formatTime(Progress.veinIntervalAt(level))}',
};

String formatMineHeroValue(MineHeroUpgrade upgrade, int level) {
  final value = Progress.mineHeroValueAt(upgrade, level);
  return switch (upgrade) {
    MineHeroUpgrade.attackSpeed => '+${((value - 1) * 100).round()}%',
    MineHeroUpgrade.criticalHits => '${formatPercent(value)} chance',
    MineHeroUpgrade.regeneration => '${formatPercent(value)} health/s',
  };
}

class _Rising {
  _Rising(this.text, this.color);

  static const double seconds = 1.6;

  final String text;
  final Color color;
  double age = 0;
}

/// Inside the mine: an earth wall held up by wooden beams, a lantern, a
/// minecart, and miner cats in helmets swinging their pickaxes at the ore.
class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.time, required this.mine, required this.rising});

  static const double height = 230;
  static const double _floor = 200;

  /// Miners drawn at most. More are counted in a label.
  static const int _shownMiners = 4;

  /// Where a rich vein can appear on the wall, one for each of
  /// [Balance.veinSpots], and how near a tap must be.
  static const List<Offset> veinSpots = [
    Offset(140, 62),
    Offset(204, 92),
    Offset(92, 86),
    Offset(252, 52),
  ];
  static const double veinReach = 34;

  final double time;
  final Mine mine;
  final List<_Rising> rising;

  static const Color _earth = Color(0xFF6E5646);
  static const Color _darkEarth = Color(0xFF5E4838);
  static const Color _floorColor = Color(0xFF4E3C30);
  static const Color _wood = Color(0xFFA0744A);
  static const Color _darkWood = Color(0xFF7A5434);
  static const Color _rail = Color(0xFF8E9BB3);
  static const Color _lamp = Color(0xFFFFE28A);

  /// A grey cat, so the miners are not mistaken for the hero.
  static const Map<String, Color> _catPalette = {
    'o': ink,
    'f': Color(0xFFBDB4AA),
    'd': Color(0xFF928A82),
    'w': Color(0xFFF4EEE6),
    'p': Color(0xFFFF8FA0),
    'e': ink,
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': ink,
  };

  static const Map<String, Color> _helmetPalette = {
    'o': ink,
    'y': Color(0xFFF2C230),
    'w': Color(0xFFFFF6C0),
  };

  static const Map<String, Color> _pickaxePalette = {
    'i': Color(0xFF8E9BB3),
    'h': Color(0xFF6B4A2E),
  };

  /// Lumps of ore in the rock face: x, y.
  static const List<(double, double)> _lumps = [
    (300, 40),
    (326, 74),
    (296, 104),
    (330, 132),
  ];

  /// The ore shown in the rock: where the deepest miners are, or the deepest
  /// depth when nobody digs.
  Ore get _shownOre {
    for (var depth = mine.unlockedDepths - 1; depth >= 0; depth--) {
      if (mine.minersAt(depth) > 0) {
        return Mine.oreAt(depth);
      }
    }
    return Mine.oreAt(mine.unlockedDepths - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final ore = _shownOre;
    _background(canvas, size, ore);
    _cart(canvas, ore);
    _vein(canvas);
    if (mine.moleSeconds > 0) {
      _mole(canvas);
    }

    final digging = mine.minerCount - mine.idleMiners;
    final shown = min(mine.minerCount, _shownMiners);
    for (var i = 0; i < shown; i++) {
      // Miners at a depth swing; idle ones rest at the back.
      _miner(canvas, Offset(288 - i * 54.0, _floor), i, i < digging);
    }
    if (mine.minerCount > _shownMiners) {
      _label(
        canvas,
        '+${mine.minerCount - _shownMiners}',
        const Offset(52, 150),
        const Color(0xFFF6EBD3),
        16,
      );
    }

    for (final text in rising) {
      final t = text.age / _Rising.seconds;
      _label(
        canvas,
        text.text,
        Offset(size.width / 2, 92 - t * 50),
        text.color.withValues(alpha: 1 - t * t),
        18,
        outline: true,
      );
    }
  }

  void _background(Canvas canvas, Size size, Ore ore) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, _floor),
      Paint()..color = _earth,
    );
    // Stones in the earth.
    final stone = Paint()..color = _darkEarth;
    for (var i = 0; i < 26; i++) {
      final x = (i * 53 % 360).toDouble();
      final y = 10.0 + (i * 37 % 180);
      canvas.drawRect(Rect.fromLTWH(x, y, 10 + i % 3 * 4, 6), stone);
    }
    // The lamp lights the middle of the wall.
    canvas.drawCircle(
      const Offset(180, 60),
      120,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(180, 60), 120, [
          _lamp.withValues(alpha: 0.28 + 0.03 * sin(time * 3)),
          _lamp.withValues(alpha: 0),
        ]),
    );
    // Ore in the rock face on the right.
    for (final (x, y) in _lumps) {
      _drawArt(canvas, oreArt, orePalette(ore), 3, Offset(x, y));
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _floor, size.width, size.height - _floor),
      Paint()..color = _floorColor,
    );
    // Rails for the cart.
    final rail = Paint()..color = _rail;
    canvas.drawRect(Rect.fromLTWH(0, _floor + 10, 110, 3), rail);
    for (var x = 6.0; x < 110; x += 18) {
      canvas.drawRect(
        Rect.fromLTWH(x, _floor + 6, 6, 12),
        Paint()..color = _darkWood,
      );
    }
    canvas.drawRect(Rect.fromLTWH(0, _floor + 10, 110, 3), rail);
    // Beams: two posts and one across.
    final outline = Paint()..color = ink;
    final wood = Paint()..color = _wood;
    for (final x in [8.0, 346.0]) {
      canvas
        ..drawRect(Rect.fromLTWH(x, 18, 16, _floor - 18), outline)
        ..drawRect(Rect.fromLTWH(x + 2, 20, 12, _floor - 20), wood);
    }
    canvas
      ..drawRect(const Rect.fromLTWH(0, 8, 360, 16), outline)
      ..drawRect(const Rect.fromLTWH(0, 10, 360, 12), wood);
    // The lantern hangs from the beam.
    canvas
      ..drawRect(const Rect.fromLTWH(179, 22, 2, 18), outline)
      ..drawRect(const Rect.fromLTWH(172, 40, 16, 20), outline)
      ..drawRect(const Rect.fromLTWH(175, 43, 10, 14), Paint()..color = _lamp);
  }

  /// The rich vein: ore glowing in the wall, shaking and cracking as it is
  /// tapped, and fading at the end.
  void _vein(Canvas canvas) {
    final vein = mine.vein;
    if (vein == null) {
      return;
    }
    final center = veinSpots[vein.spot];
    final fade = ((Balance.veinSeconds - vein.age) / 6).clamp(0.0, 1.0);
    final palette = orePalette(mine.deepestOre);
    canvas.drawCircle(
      center,
      30,
      Paint()
        ..color = palette['l']!.withValues(
          alpha: (0.45 + 0.2 * sin(time * 5)) * fade,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    final shake = vein.taps == 0 ? 0.0 : sin(time * 40) * vein.taps * 0.6;
    const pixel = 4.0;
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
    _drawArt(
      canvas,
      oreArt,
      palette,
      pixel,
      center -
          Offset(oreArt.width * pixel / 2 - shake, oreArt.height * pixel / 2),
    );
    // A crack for each tap.
    final crack = Paint()
      ..color = ink
      ..strokeWidth = 2;
    for (var i = 0; i < vein.taps; i++) {
      final angle = i * 2.1;
      canvas.drawLine(
        center,
        center + Offset(cos(angle) * 18, sin(angle) * 14),
        crack,
      );
    }
    canvas.restore();
  }

  /// The friendly mole, peeking out of the floor by the rock face.
  void _mole(Canvas canvas) {
    final bob = max(0.0, sin(time * 2)) * 4;
    _drawArt(
      canvas,
      moleArt,
      _molePalette,
      2,
      Offset(318, _floor - moleArt.height * 2 + 6 - bob),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(332, _floor + 6), width: 44, height: 14),
      Paint()..color = const Color(0xFF6E5646),
    );
  }

  static const Map<String, Color> _molePalette = {
    'o': ink,
    'm': Color(0xFF7A6A78),
    'n': Color(0xFFFF8FA0),
    'e': ink,
    'c': Color(0xFFF2E6D2),
  };

  static const Map<String, Color> _kittenPalette = {
    'o': ink,
    'f': Color(0xFFF6F0E8),
    'd': Color(0xFFE2D4C4),
    'w': Color(0xFFFFFFFF),
    'p': Color(0xFFFF8FA0),
    'e': ink,
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': ink,
  };

  /// A minecart with a pile of the ore on the rails, or the kitten riding it
  /// while it helps.
  void _cart(Canvas canvas, Ore ore) {
    final outline = Paint()..color = ink;
    const left = 24.0;
    const top = _floor - 26;
    canvas
      ..drawRect(const Rect.fromLTWH(left, top, 64, 24), outline)
      ..drawRect(
        const Rect.fromLTWH(left + 2, top + 2, 60, 20),
        Paint()..color = const Color(0xFF7D8696),
      );
    if (mine.kittenSeconds > 0) {
      const pixel = 1.5;
      _drawArt(
        canvas,
        characterArt,
        _kittenPalette,
        pixel,
        Offset(
          left + 32 - characterArt.width * pixel / 2,
          top + 4 - characterArt.height * pixel,
        ),
      );
    } else {
      for (var i = 0; i < 3; i++) {
        _drawArt(
          canvas,
          oreArt,
          orePalette(ore),
          2,
          Offset(left + 4 + i * 20, top - 12 + (i == 1 ? -4 : 0)),
        );
      }
    }
    for (final x in [left + 12, left + 52]) {
      canvas
        ..drawCircle(Offset(x, _floor + 2), 7, outline)
        ..drawCircle(Offset(x, _floor + 2), 4, Paint()..color = _rail);
    }
  }

  /// A miner cat standing on the floor at [feet], facing the rock face.
  void _miner(Canvas canvas, Offset feet, int index, bool digging) {
    const pixel = 2.0;
    final art = characterArt;
    final topLeft = feet - Offset(art.width * pixel / 2, art.height * pixel);
    // Blinks now and then, each at its own time.
    final blinking = (time + index * 1.3) % 4.1 < 0.15;
    _drawArt(
      canvas,
      blinking ? characterBlinkArt : characterArt,
      _catPalette,
      pixel,
      topLeft,
    );
    _drawArt(
      canvas,
      minerHelmetArt,
      _helmetPalette,
      pixel,
      topLeft + Offset(5 * pixel, (4 - minerHelmetArt.height + 1) * pixel),
    );
    // The pickaxe swings down onto the rock and back up.
    final swing = digging ? (sin(time * 6 + index * 1.7) + 1) / 2 : 0.0;
    // Resting idle miners hold it down by their side.
    final angle = digging ? -0.2 + swing * 1.3 : 2.8;
    final hand = topLeft + Offset((art.width - 2) * pixel, 13 * pixel);
    const handle = 2.5;
    canvas
      ..save()
      ..translate(hand.dx, hand.dy)
      ..rotate(angle)
      // The end of the handle is in the paw.
      ..translate(-pickaxeArt.width * handle / 2, -pickaxeArt.height * handle);
    pickaxeArt.render(canvas, handle, _pickaxePalette);
    canvas.restore();
  }

  static void _label(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize, {
    bool outline = false,
  }) {
    TextPainter painter(Paint? foreground) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: foreground == null ? color : null,
          foreground: foreground,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final fill = painter(null);
    final at = center - Offset(fill.width / 2, fill.height / 2);
    if (outline) {
      painter(
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = ink.withValues(alpha: color.a),
      ).paint(canvas, at);
    }
    fill.paint(canvas, at);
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
