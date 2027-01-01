import 'dart:async';

import 'package:flutter/widgets.dart';

import '../format.dart';
import '../idle_game.dart';
import '../model/progress.dart';
import '../model/upgrade.dart';

const Color _ink = Color(0xFF4A3A34);
const Color _paper = Color(0xFFF6EBD3);

/// The list of upgrades, shown over the battle. The battle keeps running.
class UpgradesPopup extends StatefulWidget {
  const UpgradesPopup({super.key, required this.game});

  static const String id = 'upgrades';

  final IdleGame game;

  @override
  State<UpgradesPopup> createState() => _UpgradesPopupState();
}

class _UpgradesPopupState extends State<UpgradesPopup> {
  // Gold keeps coming in while the popup is open.
  late final Timer _refresh = Timer.periodic(
    const Duration(milliseconds: 250),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _refresh;
  }

  @override
  void dispose() {
    _refresh.cancel();
    super.dispose();
  }

  void _close() => widget.game.overlays.remove(UpgradesPopup.id);

  @override
  Widget build(BuildContext context) {
    final progress = widget.game.progress;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(color: _ink, fontSize: 14),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('upgrades-backdrop'),
                onTap: _close,
                child: const ColoredBox(color: Color(0x664A3A34)),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 340,
                  maxHeight: 460,
                ),
                child: Container(
                  margin: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _paper,
                    border: Border.all(color: _ink, width: 3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Header(gold: progress.gold, onClose: _close),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          children: [
                            for (final upgrade in Upgrade.values)
                              _UpgradeRow(
                                upgrade: upgrade,
                                progress: progress,
                                onBuy: () =>
                                    setState(() => widget.game.buy(upgrade)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.gold, required this.onClose});

  final int gold;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      child: Row(
        children: [
          // Shrinks instead of overflowing on narrow screens or large text.
          const Expanded(
            child: _FitText(
              'Upgrades',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: _FitText(
              '${formatAmount(gold)} gold',
              alignment: Alignment.centerRight,
              style: const TextStyle(
                color: Color(0xFFA8740A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _PixelButton(
            key: const ValueKey('upgrades-close'),
            label: 'X',
            width: 34,
            onTap: onClose,
          ),
        ],
      ),
    );
  }
}

class _UpgradeRow extends StatelessWidget {
  const _UpgradeRow({
    required this.upgrade,
    required this.progress,
    required this.onBuy,
  });

  final Upgrade upgrade;
  final Progress progress;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final level = progress.levelOf(upgrade);
    final cost = progress.costOf(upgrade);
    final now = formatUpgradeValue(upgrade, Progress.valueAt(upgrade, level));
    final next = cost == null
        ? ''
        : '  »  ${formatUpgradeValue(upgrade, Progress.valueAt(upgrade, level + 1))}';
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FitText(
                  '${upgradeNames[upgrade]}  ·  Lv $level',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                _FitText(
                  '$now$next',
                  style: const TextStyle(color: Color(0xFF6E5A4E)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _PixelButton(
            key: ValueKey('buy-${upgrade.name}'),
            label: cost == null ? 'Max' : '${formatAmount(cost)} gold',
            width: 92,
            onTap: progress.canBuy(upgrade) ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

/// Matches the buttons drawn in the game. Disabled when [onTap] is null.
class _PixelButton extends StatefulWidget {
  const _PixelButton({
    super.key,
    required this.label,
    required this.width,
    required this.onTap,
  });

  final String label;
  final double width;
  final VoidCallback? onTap;

  @override
  State<_PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<_PixelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final Color fill;
    if (!enabled) {
      fill = const Color(0xFFD9CBB8);
    } else if (_pressed) {
      fill = const Color(0xFFE2D3B0);
    } else {
      fill = const Color(0xFFFFF3D6);
    }
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap!();
            }
          : null,
      child: Container(
        width: widget.width,
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: _ink, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: _FitText(
          widget.label,
          alignment: Alignment.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: enabled ? _ink : const Color(0xFF9A8878),
          ),
        ),
      ),
    );
  }
}

/// One line of text that shrinks to fit the space it is given.
class _FitText extends StatelessWidget {
  const _FitText(
    this.text, {
    required this.style,
    this.alignment = Alignment.centerLeft,
  });

  final String text;
  final TextStyle style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, style: style, maxLines: 1),
    );
  }
}

const Map<Upgrade, String> upgradeNames = {
  Upgrade.damage: 'Damage',
  Upgrade.attackSpeed: 'Attack speed',
  Upgrade.health: 'Health',
  Upgrade.targets: 'Targets',
  Upgrade.maxEnemies: 'Max enemies',
};

String formatUpgradeValue(Upgrade upgrade, double value) =>
    upgrade == Upgrade.attackSpeed
    ? '${value.toStringAsFixed(1)}/s'
    : formatAmount(value);
