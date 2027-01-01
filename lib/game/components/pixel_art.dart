import 'dart:ui';

/// A drawing made of text rows, where each letter is a colour in a palette.
/// Dots are transparent.
class PixelArt {
  const PixelArt(this.rows);

  final List<String> rows;

  int get width => rows.first.length;
  int get height => rows.length;

  /// Draws with the given [pixel] size. [tint] replaces every colour.
  void render(
    Canvas canvas,
    double pixel,
    Map<String, Color> palette, {
    Color? tint,
  }) {
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final color = palette[rows[y][x]];
        if (color == null) {
          continue;
        }
        paint.color = tint ?? color;
        canvas.drawRect(
          Rect.fromLTWH(x * pixel, y * pixel, pixel, pixel),
          paint,
        );
      }
    }
  }
}

/// o outline, b body, l highlight, e eye, w eye shine, c cheek, m mouth.
const slimeArt = PixelArt([
  '....oooooo....',
  '..oobbbbbboo..',
  '.obllbbbbbbbo.',
  '.oblbbbbbbbbo.',
  'obbbbbbbbbbbbo',
  'obbewbbbbewbbo',
  'obbeebbbbeebbo',
  'obcbbbmmbbbcbo',
  'obbbbbbbbbbbbo',
  '.oooooooooooo.',
]);

/// h hair, s skin, e eye, c cheek, t tunic, b belt, p trousers, k boots.
const characterArt = PixelArt([
  '....hhhh....',
  '...hhhhhh...',
  '..hhhhhhhh..',
  '..hssssssh..',
  '..sesssses..',
  '..scsssscs..',
  '...ssssss...',
  '..tttttttt..',
  '.stttttttts.',
  '.stttttttts.',
  '..bbbbbbbb..',
  '..pppppppp..',
  '..ppp..ppp..',
  '..kkk..kkk..',
]);

/// i blade, l blade highlight, g guard, h handle.
const swordArt = PixelArt([
  '..i..',
  '.ili.',
  '.ili.',
  '.ili.',
  '.ili.',
  '.ili.',
  'ggggg',
  '..h..',
  '..h..',
]);

/// o outline, y gold, l highlight.
const coinArt = PixelArt([
  '..oooo..',
  '.oyyyyo.',
  'oylyyyyo',
  'olyyyyyo',
  'oyyyyyyo',
  'oyyyyyyo',
  '.oyyyyo.',
  '..oooo..',
]);

/// o outline, b gel, l highlight.
const gelArt = PixelArt([
  '...oo...',
  '..obbo..',
  '.obbbbo.',
  '.olbbbo.',
  'olbbbbbo',
  'obbbbbbo',
  '.obbbbo.',
  '..oooo..',
]);
