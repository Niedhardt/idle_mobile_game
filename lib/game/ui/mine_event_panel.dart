import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../balance.dart';
import '../components/monster_component.dart';
import '../components/pixel_art.dart';
import '../format.dart';
import '../idle_game.dart';
import '../model/mine.dart';
import '../model/progress.dart';
import '../model/slime_color.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// An event in the mine, played in a popup over the mine. Its reward is given
/// once it is won. Closing it before then keeps the event waiting.
class MineEventPanel extends StatefulWidget {
  const MineEventPanel({
    super.key,
    required this.game,
    required this.event,
    required this.onClose,
  });

  static const String id = 'mine-event';

  /// Where things can be tapped in the event's area, for tests.
  static const Size areaSize = _AreaPainter.size;
  static const List<Offset> gemSpots = _AreaPainter.gemSpots;
  static const List<Offset> eyeSpots = _AreaPainter.eyeSpots;
  static Offset get cartCenter => _AreaPainter.cart.center;
  static Offset get moleCenter => _AreaPainter.mole.center;

  final IdleGame game;
  final MineEvent event;
  final VoidCallback onClose;

  @override
  State<MineEventPanel> createState() => _MineEventPanelState();
}

class _MineEventPanelState extends State<MineEventPanel>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0;

  /// Given once the event is won.
  MineReward? _reward;

  /// Gems not tapped yet, by their place.
  final Set<int> _gems = {
    for (var i = 0; i < _AreaPainter.gemSpots.length; i++) i,
  };

  /// Pairs of eyes still in the tunnel, by their place, and the one that is
  /// the kitten.
  final Set<int> _eyes = {
    for (var i = 0; i < _AreaPainter.eyeSpots.length; i++) i,
  };
  late final int _kitten = widget.game.random.nextInt(
    _AreaPainter.eyeSpots.length,
  );

  /// Bats flying off from wrong eyes: their place and age.
  final List<(int, double)> _bats = [];

  /// Texts rising in the area, such as the ore of a gem.
  final List<(String, Offset, double)> _rising = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      setState(() {
        _time += dt;
        for (var i = 0; i < _bats.length; i++) {
          _bats[i] = (_bats[i].$1, _bats[i].$2 + dt);
        }
        _bats.removeWhere((bat) => bat.$2 > 1);
        for (var i = 0; i < _rising.length; i++) {
          final (text, at, age) = _rising[i];
          _rising[i] = (text, at, age + dt);
        }
        _rising.removeWhere((text) => text.$3 > 1.2);
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Progress get _progress => widget.game.progress;

  void _win() {
    _reward = _progress.finishEvent(widget.event, widget.game.random);
    widget.game.applyProgress();
  }

  void _tap(Offset at) {
    if (_reward != null) {
      return;
    }
    setState(() {
      switch (widget.event) {
        case MineEvent.gemCave:
          final gem = _nearest(_AreaPainter.gemSpots, _gems, at, 24);
          if (gem != null) {
            _gems.remove(gem);
            final ore = _progress.mine.deepestOre;
            _rising.add((
              '+${_progress.mine.hauledOre(Balance.gemHauls)} '
                  '${oreNames[ore]}',
              _AreaPainter.gemSpots[gem],
              0,
            ));
            if (_gems.isEmpty) {
              _win();
            }
          }
        case MineEvent.lostKitten:
          final pair = _nearest(_AreaPainter.eyeSpots, _eyes, at, 30);
          if (pair == _kitten) {
            _eyes.retainWhere((i) => i == pair);
            _win();
          } else if (pair != null) {
            // A bat, not the kitten. It flies off, and the player tries again.
            _eyes.remove(pair);
            _bats.add((pair, 0));
          }
        case MineEvent.treasureCart:
          if (_AreaPainter.cart.inflate(12).contains(at)) {
            _win();
          }
        case MineEvent.friendlyMole:
          if (_AreaPainter.mole.inflate(12).contains(at)) {
            _win();
          }
      }
    });
  }

  static int? _nearest(
    List<Offset> spots,
    Set<int> left,
    Offset at,
    double reach,
  ) {
    for (final i in left) {
      if ((spots[i] - at).distance <= reach) {
        return i;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final reward = _reward;
    return Popup(
      id: MineEventPanel.id,
      title: mineEventNames[widget.event]!,
      onClose: widget.onClose,
      footer: reward == null
          ? null
          : Center(
              child: PixelButton(
                key: const ValueKey('event-collect'),
                label: 'Collect',
                width: 120,
                highlighted: true,
                onTap: widget.onClose,
              ),
            ),
      children: [
        const SizedBox(height: 4),
        FitText(
          key: const ValueKey('event-text'),
          reward == null
              ? _instructions[widget.event]!
              : describeReward(reward),
          alignment: Alignment.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Center(
          child: GestureDetector(
            key: const ValueKey('event-area'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _tap(details.localPosition),
            child: CustomPaint(
              size: _AreaPainter.size,
              painter: _AreaPainter(
                event: widget.event,
                time: _time,
                won: reward != null,
                gems: _gems,
                eyes: _eyes,
                kitten: _kitten,
                bats: _bats,
                rising: _rising,
                reward: reward,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

const Map<MineEvent, String> mineEventNames = {
  MineEvent.gemCave: 'Gem cave',
  MineEvent.lostKitten: 'Lost kitten',
  MineEvent.treasureCart: 'Treasure cart',
  MineEvent.friendlyMole: 'Friendly mole',
};

/// What the banner says when an event happens.
const Map<MineEvent, String> mineEventNews = {
  MineEvent.gemCave: 'A gem cave opened in the mine!',
  MineEvent.lostKitten: 'A kitten is lost in the mine!',
  MineEvent.treasureCart: 'A treasure cart turned up in the mine!',
  MineEvent.friendlyMole: 'A friendly mole is visiting the mine!',
};

const Map<MineEvent, String> _instructions = {
  MineEvent.gemCave: 'Tap every gem',
  MineEvent.lostKitten: 'Tap the eyes that meow',
  MineEvent.treasureCart: 'Tap the cart to open it',
  MineEvent.friendlyMole: 'Tap the mole to say hello',
};

/// Such as "+2,000 gold" or "The kitten digs with you for 20:00".
String describeReward(MineReward reward) {
  final ore = reward.ore;
  final orb = reward.orb;
  if (ore != null) {
    return '+${formatAmount(reward.amount)} ${oreName(ore)}';
  }
  if (orb != null) {
    return '+${formatAmount(reward.amount)} ${orbName(orb)}';
  }
  if (reward.gold > 0) {
    return '+${formatAmount(reward.gold)} gold';
  }
  if (reward.kittenSeconds > 0) {
    return 'The kitten digs with you for ${formatTime(reward.kittenSeconds)}';
  }
  return 'Digging is twice as fast for ${formatTime(reward.moleSeconds)}';
}

/// The dark place where an event is played.
class _AreaPainter extends CustomPainter {
  _AreaPainter({
    required this.event,
    required this.time,
    required this.won,
    required this.gems,
    required this.eyes,
    required this.kitten,
    required this.bats,
    required this.rising,
    required this.reward,
  });

  static const Size size = Size(280, 190);

  static const List<Offset> gemSpots = [
    Offset(40, 50),
    Offset(100, 30),
    Offset(170, 44),
    Offset(236, 36),
    Offset(60, 120),
    Offset(130, 100),
    Offset(196, 124),
    Offset(246, 100),
  ];

  static const List<Offset> eyeSpots = [
    Offset(60, 90),
    Offset(140, 120),
    Offset(220, 80),
  ];

  static final Rect cart = Rect.fromCenter(
    center: const Offset(140, 120),
    width: 120,
    height: 60,
  );

  static final Rect mole = Rect.fromCenter(
    center: const Offset(140, 110),
    width: 70,
    height: 60,
  );

  final MineEvent event;
  final double time;
  final bool won;
  final Set<int> gems;
  final Set<int> eyes;
  final int kitten;
  final List<(int, double)> bats;
  final List<(String, Offset, double)> rising;
  final MineReward? reward;

  static const List<Color> _gemColors = [
    Color(0xFFE0455A),
    Color(0xFF4A8AE8),
    Color(0xFF3CC47A),
    Color(0xFFA864E0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3A2E28),
    );
    final stone = Paint()..color = const Color(0xFF4A3C34);
    for (var i = 0; i < 14; i++) {
      canvas.drawRect(
        Rect.fromLTWH((i * 71 % 270).toDouble(), 8.0 + i * 43 % 170, 14, 6),
        stone,
      );
    }
    switch (event) {
      case MineEvent.gemCave:
        _gemCave(canvas);
      case MineEvent.lostKitten:
        _tunnel(canvas);
      case MineEvent.treasureCart:
        _cart(canvas);
      case MineEvent.friendlyMole:
        _mole(canvas);
    }
    for (final (text, at, age) in rising) {
      _text(
        canvas,
        text,
        at - Offset(0, 16 + age * 30),
        const Color(0xFFFFF1A8).withValues(alpha: 1 - age / 1.2),
        14,
      );
    }
  }

  void _gemCave(Canvas canvas) {
    for (final i in gems) {
      final color = _gemColors[i % _gemColors.length];
      // Each gem sparkles at its own time.
      final glow = 0.25 + 0.2 * sin(time * 3 + i);
      canvas.drawCircle(
        gemSpots[i],
        18,
        Paint()
          ..color = color.withValues(alpha: glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      _art(
        canvas,
        gemArt,
        {
          'o': ink,
          'b': color,
          'l': const Color(0xFFFFFFFF),
          'd': Color.lerp(color, ink, 0.4)!,
        },
        3,
        gemSpots[i],
      );
    }
  }

  void _tunnel(Canvas canvas) {
    // The tunnel gets darker towards the back.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(140, 100), width: 250, height: 150),
      Paint()..color = const Color(0xFF221A16),
    );
    for (final i in eyes) {
      final at = eyeSpots[i];
      if (won && i == kitten) {
        _art(canvas, characterArt, _kittenPalette, 2, at + const Offset(0, 8));
        continue;
      }
      // Everyone blinks now and then.
      final blinking = (time + i * 0.9) % 3.2 < 0.15;
      final eye = Paint()..color = const Color(0xFFF2D048);
      for (final side in [-9.0, 9.0]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: at + Offset(side, 0),
            width: 8,
            height: blinking ? 2 : 8,
          ),
          eye,
        );
      }
      // The kitten meows for a moment every two seconds.
      if (i == kitten && time % 2 < 0.8) {
        _text(
          canvas,
          'meow',
          at - const Offset(0, 22),
          const Color(0xFFF6EBD3),
          13,
        );
      }
    }
    for (final (i, age) in bats) {
      final flap = (age * 10).floor().isEven;
      _art(
        canvas,
        flap ? batUpArt : batDownArt,
        MonsterComponent.paletteFor(SlimeColor.purple),
        2,
        eyeSpots[i] - Offset(-age * 40, age * 90),
        alpha: 1 - age,
      );
    }
  }

  void _cart(Canvas canvas) {
    final outline = Paint()..color = ink;
    final open = won;
    canvas
      ..drawRect(cart, outline)
      ..drawRect(cart.deflate(3), Paint()..color = const Color(0xFF8A6A48));
    for (final x in [cart.left + 24, cart.right - 24]) {
      canvas
        ..drawCircle(Offset(x, cart.bottom + 4), 10, outline)
        ..drawCircle(
          Offset(x, cart.bottom + 4),
          6,
          Paint()..color = const Color(0xFF8E9BB3),
        );
    }
    if (!open) {
      // A lid with a gold lock, which shakes a little.
      final shake = sin(time * 8) * 1.5;
      canvas
        ..drawRect(
          Rect.fromLTWH(cart.left - 4 + shake, cart.top - 14, 128, 16),
          outline,
        )
        ..drawRect(
          Rect.fromLTWH(cart.left - 1 + shake, cart.top - 11, 122, 10),
          Paint()..color = const Color(0xFFA07A50),
        )
        ..drawRect(
          Rect.fromLTWH(cart.center.dx - 6 + shake, cart.top - 8, 12, 12),
          Paint()..color = const Color(0xFFF2C230),
        );
      return;
    }
    // Opened: what it held rises out.
    final orb = reward?.orb;
    final at = Offset(cart.center.dx, cart.top - 20 - sin(time * 3) * 4);
    if (orb != null) {
      _art(canvas, gelOrbArt, MonsterComponent.paletteFor(orb.color), 4, at);
    } else {
      for (var i = -1; i <= 1; i++) {
        _art(
          canvas,
          coinArt,
          coinPalette,
          3,
          at + Offset(i * 26.0, i.abs() * 8.0),
        );
      }
    }
  }

  void _mole(Canvas canvas) {
    // A mound of earth, with the mole looking out and ducking now and then.
    final up = won ? 1.0 : (0.6 + 0.4 * sin(time * 2)).clamp(0.0, 1.0);
    final head = Offset(mole.center.dx, mole.bottom - 10 - up * 30);
    _art(canvas, moleArt, _molePalette, 4, head);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(mole.center.dx, mole.bottom + 10),
        width: 130,
        height: 44,
      ),
      Paint()..color = const Color(0xFF6E5646),
    );
    if (won) {
      _text(
        canvas,
        '♥',
        head - const Offset(0, 40),
        const Color(0xFFFF8FA0),
        22,
      );
    }
  }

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

  static const Map<String, Color> _molePalette = {
    'o': ink,
    'm': Color(0xFF7A6A78),
    'n': Color(0xFFFF8FA0),
    'e': ink,
    'c': Color(0xFFF2E6D2),
  };

  /// Draws [art] centred on [center].
  static void _art(
    Canvas canvas,
    PixelArt art,
    Map<String, Color> palette,
    double pixel,
    Offset center, {
    double alpha = 1,
  }) {
    canvas
      ..save()
      ..translate(
        center.dx - art.width * pixel / 2,
        center.dy - art.height * pixel / 2,
      );
    if (alpha < 1) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1)),
      );
      art.render(canvas, pixel, palette);
      canvas.restore();
    } else {
      art.render(canvas, pixel, palette);
    }
    canvas.restore();
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_AreaPainter old) => true;
}
