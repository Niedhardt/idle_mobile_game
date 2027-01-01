import 'dart:async';

import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';

const Color ink = Color(0xFF4A3A34);
const Color paper = Color(0xFFF6EBD3);
const Color goldInk = Color(0xFFA8740A);
const Color softInk = Color(0xFF6E5A4E);
const Color rowColor = Color(0xFFFFF8E8);

/// A popup over the battle, which keeps running. Tapping outside it or on X
/// closes it. The keys of the backdrop and X are "[id]-backdrop" and
/// "[id]-close".
class Popup extends StatelessWidget {
  const Popup({
    super.key,
    required this.id,
    required this.title,
    required this.onClose,
    required this.children,
    this.trailing,
  });

  final String id;
  final String title;
  final VoidCallback onClose;
  final List<Widget> children;

  /// Shown between the title and X, such as the player's gold.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(color: ink, fontSize: 14),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: ValueKey('$id-backdrop'),
                onTap: onClose,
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
                    color: paper,
                    border: Border.all(color: ink, width: 3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          children: children,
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

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      child: Row(
        children: [
          // Shrinks instead of overflowing on narrow screens or large text.
          Expanded(
            child: FitText(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(child: trailing!),
          ],
          const SizedBox(width: 10),
          PixelButton(
            key: ValueKey('$id-close'),
            label: 'X',
            width: 34,
            onTap: onClose,
          ),
        ],
      ),
    );
  }
}

/// Rebuilds a popup a few times a second, as gold and gel keep coming in.
mixin Refreshing<T extends StatefulWidget> on State<T> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }
}

/// One row in a popup's list.
class PopupRow extends StatelessWidget {
  const PopupRow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: rowColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: child,
    );
  }
}

/// Matches the buttons drawn in the game. Disabled when [onTap] is null.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.width,
    required this.onTap,
  });

  final String label;
  final double width;
  final VoidCallback? onTap;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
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
          border: Border.all(color: ink, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: FitText(
          widget.label,
          alignment: Alignment.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: enabled ? ink : const Color(0xFF9A8878),
          ),
        ),
      ),
    );
  }
}

/// One line of text that shrinks to fit the space it is given.
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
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

/// Pixel art as a widget.
class PixelArtIcon extends StatelessWidget {
  const PixelArtIcon(this.art, this.palette, {super.key, this.pixel = 3});

  final PixelArt art;
  final Map<String, Color> palette;
  final double pixel;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(art.width * pixel, art.height * pixel),
      painter: _PixelArtPainter(art, palette, pixel),
    );
  }
}

class _PixelArtPainter extends CustomPainter {
  _PixelArtPainter(this.art, this.palette, this.pixel);

  final PixelArt art;
  final Map<String, Color> palette;
  final double pixel;

  @override
  void paint(Canvas canvas, Size size) => art.render(canvas, pixel, palette);

  @override
  bool shouldRepaint(_PixelArtPainter old) =>
      old.art != art || old.palette != palette || old.pixel != pixel;
}
