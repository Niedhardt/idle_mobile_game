import 'dart:async';

import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';

const Color ink = Color(0xFF4A3A34);
const Color paper = Color(0xFFF6EBD3);
const Color goldInk = Color(0xFFA8740A);
const Color softInk = Color(0xFF6E5A4E);
const Color rowColor = Color(0xFFFFF8E8);
const Color highlight = Color(0xFF8FDCC2);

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
    this.footer,
  });

  final String id;
  final String title;
  final VoidCallback onClose;
  final List<Widget> children;

  /// Shown between the title and X, such as the player's gold.
  final Widget? trailing;

  /// Shown below the list, where it never scrolls away, such as a button.
  final Widget? footer;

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
                      if (footer != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: footer,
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

/// Rebuilds a popup a few times a second, as gold and materials keep coming in.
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
    this.highlighted = false,
    this.icon,
  });

  final String label;

  /// Shown before the label, such as the resource of a price.
  final Widget? icon;
  final double width;
  final VoidCallback? onTap;

  /// Shown in the highlight colour, such as the bar being transmuted.
  final bool highlighted;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final Color fill;
    if (widget.highlighted) {
      fill = highlight;
    } else if (!enabled) {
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Opacity(opacity: enabled ? 1 : 0.5, child: widget.icon),
                const SizedBox(width: 4),
              ],
              Text(
                widget.label,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: enabled || widget.highlighted
                      ? ink
                      : const Color(0xFF9A8878),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button with a pixel art icon, matching the buttons drawn in the game.
/// [selected] shows it in the highlight colour.
class PixelIconButton extends StatelessWidget {
  const PixelIconButton({
    super.key,
    required this.art,
    required this.onTap,
    this.selected = false,
    this.width = 56,
    this.height = 36,
    this.palette = const {'o': ink},
  });

  final PixelArt art;
  final Map<String, Color> palette;
  final VoidCallback onTap;
  final bool selected;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? highlight : const Color(0xFFFFF3D6),
          border: Border.all(color: ink, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: PixelArtIcon(art, palette, pixel: 2),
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
