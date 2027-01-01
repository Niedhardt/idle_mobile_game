import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../components/pixel_art.dart';
import '../components/monster_component.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/game_material.dart';
import '../model/monster.dart';
import '../model/progress.dart';
import '../model/slime_color.dart';
import '../model/transmuter.dart';
import '../model/upgrade.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// The transmutationist's view. It fills the screen, and the battle keeps
/// running
/// behind it.
class TransmutationistView extends StatefulWidget {
  const TransmutationistView({super.key, required this.game});

  static const String id = 'transmutationist';

  final IdleGame game;

  @override
  State<TransmutationistView> createState() => _TransmutationistViewState();
}

enum TransmutationistTab { transmuting, transmuteUpgrades, heroUpgrades }

class _TransmutationistViewState extends State<TransmutationistView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Seconds since the view opened, for the animations.
  double _time = 0;
  TransmutationistTab _tab = TransmutationistTab.transmuting;

  /// Texts rising from the circle, such as a finished bar.
  final List<_Rising> _rising = [];

  /// How long ago the circle was tapped, for a small pulse.
  double _sinceTap = 1;

  Transmuter get _transmuter => widget.game.progress.transmuter;

  @override
  void initState() {
    super.initState();
    _transmuter.onOrbDone = (orb) => _rising.add(
      _Rising(
        '+1 ${orbName(orb)}',
        MonsterComponent.paletteFor(orb.color)['o']!,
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
    _transmuter.onOrbDone = null;
    super.dispose();
  }

  void _close() => widget.game.overlays.remove(TransmutationistView.id);

  void _tapCircle() {
    _transmuter.help();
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
              key: const ValueKey('transmutationist-back'),
              label: 'Back',
              width: 64,
              onTap: _close,
            ),
            const Expanded(
              child: FitText(
                'Transmutationist',
                alignment: Alignment.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            PixelIconButton(
              key: const ValueKey('transmutationist-resources'),
              art: gelOrbArt,
              palette: MonsterComponent.paletteFor(SlimeColor.green),
              width: 64,
              height: 32,
              onTap: () =>
                  widget.game.overlays.add(ResourcesPopup.transmutationistId),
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
                transmuting: _soonestCircle != null,
                orb: _transmuter.selected,
                sinceTap: _sinceTap,
                rising: _rising,
              ),
            ),
          ),
          Positioned.fromRect(
            rect: _ScenePainter.circle,
            child: GestureDetector(
              key: const ValueKey('circle'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _tapCircle(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return switch (_tab) {
      TransmutationistTab.transmuting => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        children: [
          _circleStatus(),
          for (final material in GameMaterial.values) _orbRow(material),
        ],
      ),
      TransmutationistTab.transmuteUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const _Heading('Transmutationist upgrades'),
          for (final upgrade in TransmuteUpgrade.values) _transmuteRow(upgrade),
        ],
      ),
      TransmutationistTab.heroUpgrades => ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          const _Heading('Hero upgrades'),
          for (final upgrade in HeroUpgrade.values) _heroRow(upgrade),
        ],
      ),
    };
  }

  Widget _transmuteRow(TransmuteUpgrade upgrade) {
    final progress = widget.game.progress;
    final level = progress.transmuteLevelOf(upgrade);
    final cost = progress.transmuteCostOf(upgrade);
    return _UpgradeRow(
      buttonKey: 'buy-transmute-${upgrade.name}',
      name: transmuteUpgradeNames[upgrade]!,
      level: level,
      now: formatTransmuteValue(upgrade, level),
      next: cost == null ? null : formatTransmuteValue(upgrade, level + 1),
      cost: cost,
      canPay: cost != null && progress.canPay(cost),
      onBuy: () => setState(() => progress.buyTransmute(upgrade)),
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

  /// The circle whose bar is done first, or null when none is transmuting.
  int? get _soonestCircle {
    int? soonest;
    for (var i = 0; i < _transmuter.circleCount; i++) {
      if (_transmuter.isTransmuting(i) &&
          (soonest == null ||
              _transmuter.secondsLeft(i)! <
                  _transmuter.secondsLeft(soonest)!)) {
        soonest = i;
      }
    }
    return soonest;
  }

  Widget _circleStatus() {
    final orb = _transmuter.selected;
    final soonest = _soonestCircle;
    final String status;
    if (orb == null) {
      status = 'Pick an orb to make';
    } else if (soonest != null) {
      status =
          '${orbName(orb)}  ·  '
          '${formatTime(_transmuter.secondsLeft(soonest)!)} left';
    } else {
      status =
          'Waiting for ${materialNames[orb]!.toLowerCase()}  ·  '
          '${_transmuter.materials[orb]} / ${_transmuter.materialsFor(orb)}';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(
            key: const ValueKey('circle-status'),
            status,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          // One bar for each circle, thinner when there are several.
          for (var i = 0; i < _transmuter.circleCount; i++)
            Container(
              height: _transmuter.circleCount == 1 ? 12 : 8,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF9A8878),
                border: Border.all(color: ink, width: 2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _transmuter.fractionOf(i).clamp(0, 1),
                child: const ColoredBox(color: Color(0xFF5FC4A8)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _orbRow(GameMaterial orb) {
    final stats = Balance.orbs[orb]!;
    final unlocked = _transmuter.isUnlocked(orb);
    final selected = _transmuter.selected == orb;
    return PopupRow(
      child: Row(
        children: [
          SizedBox(width: 30, child: Center(child: orbIcon(orb))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '${orbName(orb)}  ·  ${_transmuter.orbs[orb]}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  unlocked
                      ? '${_transmuter.materialsFor(orb)} '
                            '${materialNames[orb]!.toLowerCase()}'
                            '  ·  ${formatTime(stats.seconds)}'
                      : 'Unlocks with an upgrade',
                  style: const TextStyle(color: softInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey('transmute-${orb.name}'),
            label: !unlocked
                ? 'Locked'
                : selected
                ? 'Transmuting'
                : 'Transmute',
            width: 84,
            highlighted: selected,
            onTap: unlocked && !selected
                ? () => setState(() => _transmuter.select(orb))
                : null,
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(TransmutationistTab tab, PixelArt art, String key) =>
        PixelIconButton(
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
          tab(TransmutationistTab.transmuting, flaskIconArt, 'tab-transmuting'),
          tab(
            TransmutationistTab.transmuteUpgrades,
            circleIconArt,
            'tab-upgrades',
          ),
          tab(TransmutationistTab.heroUpgrades, pawIconArt, 'tab-hero'),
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

/// An upgrade paid with materials or orbs: its level, what it gives now and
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
  final Price? cost;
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
            label: cost == null ? 'Max' : formatAmount(cost.last.amount),
            icon: cost == null ? null : _priceStart(cost),
            width: cost != null && cost.length > 1 ? 112 : 84,
            onTap: canPay ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

/// The icon of one cost in a price.
Widget costIcon(Cost cost) => switch (cost.resource) {
  Resource.material => materialIcon(cost.material, pixel: 2),
  Resource.orb => orbIcon(cost.material, pixel: 2),
};

/// Everything on a price button before its last amount: the icons and
/// amounts of the other costs, then the last cost's icon. For example the
/// blue gel orb icon, 10, the green wing orb icon, and then the label 2.
Widget _priceStart(Price price) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final cost in price.take(price.length - 1)) ...[
      costIcon(cost),
      const SizedBox(width: 3),
      Text(
        formatAmount(cost.amount),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(width: 6),
    ],
    costIcon(price.last),
  ],
);

const Map<SlimeColor, String> colourNames = {
  SlimeColor.green: 'Green',
  SlimeColor.blue: 'Blue',
  SlimeColor.red: 'Red',
  SlimeColor.purple: 'Purple',
};

const Map<TransmuteUpgrade, String> transmuteUpgradeNames = {
  TransmuteUpgrade.transmutingSpeed: 'Transmuting speed',
  TransmuteUpgrade.nextColour: 'Next colour',
  TransmuteUpgrade.circles: 'Circles',
  TransmuteUpgrade.fewerMaterials: 'Fewer materials',
};

const Map<HeroUpgrade, String> heroUpgradeNames = {
  HeroUpgrade.damage: 'Damage',
  HeroUpgrade.health: 'Health',
  HeroUpgrade.gold: 'More gold',
  HeroUpgrade.materials: 'More materials',
  HeroUpgrade.fingerDamage: 'Finger damage',
  HeroUpgrade.fingerSize: 'Finger size',
};

String formatTransmuteValue(TransmuteUpgrade upgrade, int level) =>
    switch (upgrade) {
      TransmuteUpgrade.transmutingSpeed =>
        'x${Progress.transmutingSpeedAt(level).toStringAsFixed(1)}',
      // The newest colour of orb that can be made.
      TransmuteUpgrade.nextColour => colourNames[SlimeColor.values[level]]!,
      TransmuteUpgrade.circles => '${Balance.startingCircles + level}',
      TransmuteUpgrade.fewerMaterials =>
        '-${(level * Balance.fewerMaterialsStep * 100).round()}%',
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

/// The study: stone walls, shelves of bottles, the transmutation circle on
/// the floor and the transmutationist cat in its robe and hat.
class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.time,
    required this.transmuting,
    required this.orb,
    required this.sinceTap,
    required this.rising,
  });

  static const double height = 230;
  static const double _floor = 196;

  /// The middle of the circle on the floor.
  static const Offset _center = Offset(100, 208);

  /// Where the circle, and the light above it, can be tapped.
  static final Rect circle = Rect.fromLTWH(20, 90, 160, 135);

  final double time;
  final bool transmuting;

  /// The orb being made, shown floating in the light.
  final GameMaterial? orb;
  final double sinceTap;
  final List<_Rising> rising;

  static const Color _wall = Color(0xFF7E6F99);
  static const Color _mortar = Color(0xFF6D5F88);
  static const Color _floorColor = Color(0xFF5E5275);
  static const Color _floorLine = Color(0xFF54496A);
  static const Color _shelf = Color(0xFF8E6A55);
  static const Color _glow = Color(0xFF8FDCC2);
  static const Color _idle = Color(0xFF9A8CB8);

  /// A cream cat in a purple robe, so it is not mistaken for the hero.
  static const Map<String, Color> _catPalette = {
    'o': ink,
    'f': Color(0xFFF2E6D2),
    'd': Color(0xFFD8C8B0),
    'w': Color(0xFFFFF6E6),
    'p': Color(0xFFFF8FA0),
    'e': ink,
    's': Color(0xFFFFFFFF),
    'c': Color(0xFFFFA99A),
    'm': ink,
    'r': Color(0xFF5A3E8C),
    'q': Color(0xFF8A6CC4),
  };

  static const Map<String, Color> _hatPalette = {
    'o': ink,
    'h': Color(0xFF5A3E8C),
    's': Color(0xFFFFD75A),
    'b': Color(0xFFE8B84A),
  };

  /// Bottles on the shelves: x, the shelf's y, and a colour.
  static const List<(double, double, SlimeColor)> _bottles = [
    (22, 58, SlimeColor.green),
    (48, 58, SlimeColor.blue),
    (110, 58, SlimeColor.purple),
    (212, 70, SlimeColor.red),
    (238, 70, SlimeColor.green),
    (300, 70, SlimeColor.blue),
    (326, 70, SlimeColor.purple),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _background(canvas, size);
    _circle(canvas);

    final cat = Offset(224, _floor + 6 - robedCatArt.height * 4);
    // Blinks for a moment every few seconds.
    final blinking = time % 3.7 < 0.15;
    _drawArt(
      canvas,
      blinking ? robedCatBlinkArt : robedCatArt,
      _catPalette,
      4,
      cat,
    );
    // The hat's brim sits on the head, between the ears.
    _drawArt(
      canvas,
      wizardHatArt,
      _hatPalette,
      4,
      cat + Offset(5 * 4, (4 - wizardHatArt.height + 1) * 4),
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
        Offset(_center.dx - painter.width / 2, 100 - t * 50),
      );
    }
  }

  /// The circle glows, with a column of light and the orb floating in it,
  /// while transmuting. It pulses when tapped.
  void _circle(Canvas canvas) {
    final pulse = max(0.0, 0.15 - sinceTap) * 0.8;
    final color = transmuting ? _glow : _idle;
    if (transmuting) {
      final strength = 0.28 + 0.06 * sin(time * 4);
      canvas.drawRect(
        Rect.fromLTRB(_center.dx - 56, 40, _center.dx + 56, _center.dy),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 40),
            Offset(0, _center.dy),
            [_glow.withValues(alpha: 0), _glow.withValues(alpha: strength)],
          ),
      );
      canvas.drawOval(
        Rect.fromCenter(center: _center, width: 190, height: 50),
        Paint()
          ..color = _glow.withValues(alpha: strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: _center,
          width: 152 * (1 + pulse),
          height: 34 * (1 + pulse),
        ),
        ring,
      )
      ..drawOval(
        Rect.fromCenter(center: _center, width: 108, height: 22),
        ring..strokeWidth = 2,
      );
    // Runes around the circle, turning slowly while transmuting.
    final turn = transmuting ? time * 0.6 : 0;
    final rune = Paint()..color = color;
    for (var i = 0; i < 8; i++) {
      final angle = turn + i * pi / 4;
      canvas.drawRect(
        Rect.fromCenter(
          center: _center + Offset(cos(angle) * 65, sin(angle) * 14),
          width: 6,
          height: 4,
        ),
        rune,
      );
    }
    final orb = this.orb;
    if (transmuting && orb != null) {
      final bob = sin(time * 3) * 4;
      final art = orb.kind == MonsterKind.slime ? gelOrbArt : wingOrbArt;
      _drawArt(
        canvas,
        art,
        MonsterComponent.paletteFor(orb.color),
        4,
        Offset(_center.dx - art.width * 2, _center.dy - 80 + bob),
      );
    }
  }

  static void _background(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, _floor),
      Paint()..color = _wall,
    );
    // Big stone blocks.
    final mortar = Paint()..color = _mortar;
    const block = 20.0;
    for (var row = 0; row * block < _floor; row++) {
      final y = row * block;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), mortar);
      for (var x = row.isEven ? 0.0 : block; x < size.width; x += block * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, block), mortar);
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _floor, size.width, size.height - _floor),
      Paint()..color = _floorColor,
    );
    final line = Paint()..color = _floorLine;
    for (var y = _floor; y < size.height; y += 12) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), line);
    }
    // Two shelves with bottles.
    final shelf = Paint()..color = _shelf;
    canvas
      ..drawRect(const Rect.fromLTWH(12, 58, 130, 6), shelf)
      ..drawRect(const Rect.fromLTWH(204, 70, 146, 6), shelf);
    final outline = Paint()..color = ink;
    for (final (x, y, color) in _bottles) {
      final body = Paint()..color = MonsterComponent.paletteFor(color)['b']!;
      canvas
        ..drawRect(Rect.fromLTWH(x, y - 18, 16, 18), outline)
        ..drawRect(Rect.fromLTWH(x + 2, y - 16, 12, 14), body)
        ..drawRect(Rect.fromLTWH(x + 5, y - 26, 6, 8), outline)
        ..drawRect(
          Rect.fromLTWH(x + 6, y - 28, 4, 3),
          Paint()..color = const Color(0xFFC69C7E),
        );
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
