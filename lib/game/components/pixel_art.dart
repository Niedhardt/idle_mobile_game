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

/// The hero: a round, chonky cat, sitting, with its tail up.
/// o outline, f fur, d stripe, w cream, p pink, e eye, s eye shine, c cheek,
/// m mouth.
const characterArt = PixelArt([
  '........o..........o....',
  '.......ofo........ofo...',
  '.......opfoooooooofpo...',
  '......ofpffffffffffpfo..',
  '......offfdfdffdfdfffo..',
  '.....offffffdffdffffffo.',
  '.....offffffffffffffffo.',
  '....offffffffffffffffffo',
  '....offffseffffffseffffo',
  '.oo.offffeefwppwfeeffffo',
  'oddoofffccffwmmwffccfffo',
  'offfoddffffwmwwmwffffddo',
  '.offoffffffwwwwwwffffffo',
  '.offoddffffwwwwwwffffddo',
  '.offoffffffwwwwwwffffffo',
  '.offoddffffwwwwwwffffddo',
  '.offoofffffwwwwwwfffffo.',
  '.offo.offfwwwwwwwwfffo..',
  '..oo...oooooooooooooo...',
]);

/// The hero with its eyes closed, for blinking. The same size as [characterArt].
const characterBlinkArt = PixelArt([
  '........o..........o....',
  '.......ofo........ofo...',
  '.......opfoooooooofpo...',
  '......ofpffffffffffpfo..',
  '......offfdfdffdfdfffo..',
  '.....offffffdffdffffffo.',
  '.....offffffffffffffffo.',
  '....offffffffffffffffffo',
  '....offffeeffffffeeffffo',
  '.oo.offfeffewppweffefffo',
  'oddoofffccffwmmwffccfffo',
  'offfoddffffwmwwmwffffddo',
  '.offoffffffwwwwwwffffffo',
  '.offoddffffwwwwwwffffddo',
  '.offoffffffwwwwwwffffffo',
  '.offoddffffwwwwwwffffddo',
  '.offoofffffwwwwwwfffffo.',
  '.offo.offfwwwwwwwwfffo..',
  '..oo...oooooooooooooo...',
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

/// Icons for the bottom bar, drawn in one ink colour.

/// An arrow pointing up: upgrades.
const upgradesIconArt = PixelArt([
  '....oo....',
  '...oooo...',
  '..oooooo..',
  '.oooooooo.',
  'oooooooooo',
  '...oooo...',
  '...oooo...',
  '...oooo...',
  '...oooo...',
  '...oooo...',
]);

/// An anvil: the blacksmith.
const blacksmithIconArt = PixelArt([
  '..........',
  'oooooooooo',
  '.ooooooooo',
  '..oooooooo',
  '....oooo..',
  '....oooo..',
  '...oooooo.',
  '..oooooooo',
  '..oooooooo',
  '..........',
]);

/// Three dots: more.
const moreIconArt = PixelArt([
  '..........',
  '..........',
  '..........',
  '..........',
  'oo..oo..oo',
  'oo..oo..oo',
  '..........',
  '..........',
  '..........',
  '..........',
]);

/// A padlock, on buttons that are not unlocked yet.
const padlockArt = PixelArt([
  '..ooo..',
  '.o...o.',
  '.o...o.',
  'ooooooo',
  'ooo.ooo',
  'ooo.ooo',
  'ooooooo',
]);
