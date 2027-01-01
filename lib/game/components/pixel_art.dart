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

/// A bat, with its wings up and then down, in the same colours as the slime.
const batUpArt = PixelArt([
  'o....o....o....o',
  'oo...oo..oo...oo',
  'obo.obboobbo.obo',
  'oblbobebbeboblbo',
  '.obbocbmmbcobbo.',
  '..oobbbbbbbboo..',
  '....obbbbbbo....',
  '.....oooooo.....',
]);

const batDownArt = PixelArt([
  '................',
  '.....o....o.....',
  '.....oo..oo.....',
  '....obboobbo....',
  'ooooobebbebooooo',
  'obbbocbmmbcobbbo',
  '.obl.obbbbo.lbo.',
  '..o...oooo...o..',
]);

/// A bat's wing, the material bats drop.
const wingArt = PixelArt([
  '......oo',
  '....oobo',
  '..oobblo',
  '.obbbblo',
  'obbbbbbo',
  'obobobo.',
  '.o.o.o..',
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

/// A flask: the transmutationist, and its transmuting tab.
const flaskIconArt = PixelArt([
  '...oooo...',
  '....oo....',
  '....oo....',
  '...oooo...',
  '..oo..oo..',
  '.oo....oo.',
  'oooooooooo',
  'oooooooooo',
  'oooooooooo',
  '.oooooooo.',
]);

/// A transmutation circle: the transmutationist's upgrades.
const circleIconArt = PixelArt([
  '...oooo...',
  '.oo....oo.',
  '.o..oo..o.',
  'o..o..o..o',
  'o.o....o.o',
  'o.o....o.o',
  'o..o..o..o',
  '.o..oo..o.',
  '.oo....oo.',
  '...oooo...',
]);

/// The transmutationist: a cat in a robe, the same shape as the hero.
/// r robe, q robe front, and the letters of [characterArt].
const robedCatArt = PixelArt([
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
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offoorrrrrqqqqqqrrrrro.',
  '.offo.orrrqqqqqqqqrrro..',
  '..oo...oooooooooooooo...',
]);

/// [robedCatArt] with its eyes closed, for blinking.
const robedCatBlinkArt = PixelArt([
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
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offorrrrrrqqqqqqrrrrrro',
  '.offoorrrrrqqqqqqrrrrro.',
  '.offo.orrrqqqqqqqqrrro..',
  '..oo...oooooooooooooo...',
]);

/// The transmutationist's pointed hat. o outline, h hat, s star, b band.
const wizardHatArt = PixelArt([
  '..........oo......',
  '.........ohho.....',
  '.........ohhho....',
  '........ohhhho....',
  '........ohshho....',
  '.......ohhhhhho...',
  '.......ohhhhhho...',
  '......ohhhhshhho..',
  '......obbbbbbbbo..',
  'oooooooooooooooooo',
  'ohhhhhhhhhhhhhhhho',
  'oooooooooooooooooo',
]);

/// A flame: the smelting view.
const smeltingIconArt = PixelArt([
  '....o.....',
  '...oo.....',
  '...ooo..o.',
  '..oooo.oo.',
  '..ooooooo.',
  '.oooo.ooo.',
  '.ooo...oo.',
  '.ooo...oo.',
  '..oo..oo..',
  '...oooo...',
]);

/// A hammer: the blacksmith's upgrades.
const hammerIconArt = PixelArt([
  '.oooooooo.',
  '.oooooooo.',
  '.oooooooo.',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
  '..........',
]);

/// A paw: the hero's upgrades.
const pawIconArt = PixelArt([
  '..oo..oo..',
  '..oo..oo..',
  'oo......oo',
  'oo......oo',
  '...oooo...',
  '..oooooo..',
  '.oooooooo.',
  '.oooooooo.',
  '..oo..oo..',
  '..........',
]);

/// An orb of gel, made by the transmutationist. o outline, b orb, l shine.
/// Drawn with a slime colour's palette.
const gelOrbArt = PixelArt([
  '..oooooo..',
  '.obllbbbo.',
  'obllbbbbbo',
  'oblbbbbbbo',
  'obbbbbbbbo',
  'obbbbbbbbo',
  'obbbbbbbbo',
  '.obbbbbbo.',
  '..oooooo..',
]);

/// An orb of wings, with a white wing inside. w wing.
const wingOrbArt = PixelArt([
  '..oooooo..',
  '.obllbbbo.',
  'obllbbbbbo',
  'oblbbbwwbo',
  'obbbwwwwbo',
  'obwwwwwbbo',
  'obbwbwbbbo',
  '.obbbbbbo.',
  '..oooooo..',
]);

/// A pickaxe: the mine, and its digging tab.
const pickaxeIconArt = PixelArt([
  '..oooooo..',
  '.oo.oo.oo.',
  'oo..oo..oo',
  'o...oo...o',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
  '....oo....',
]);

/// A minecart full of ore: the mine's upgrades.
const cartIconArt = PixelArt([
  '..........',
  '...oooo...',
  '..oooooo..',
  'oooooooooo',
  'o........o',
  'o........o',
  '.oooooooo.',
  '..o....o..',
  '.ooo..ooo.',
  '..o....o..',
]);

/// A lump of ore in rock. o outline, s stone, t dark stone, b ore, l shine.
/// Drawn with an ore's palette.
const oreArt = PixelArt([
  '...ooooo..',
  '..osssblo.',
  '.osbbsssto',
  'osblbsssso',
  'osbbssbbso',
  'ossssbblso',
  '.ottssssto',
  '..oooooo..',
]);

/// A miner's helmet with a lamp, worn by the miner cats. o outline, y helmet,
/// w lamp.
const minerHelmetArt = PixelArt([
  '.....oooooooo.....',
  '...ooyyyyyyyyoo...',
  '..oyyyyowwoyyyyo..',
  '..oyyyyowwoyyyyo..',
  '.oyyyyyyooyyyyyyo.',
  'oooooooooooooooooo',
]);

/// A pickaxe held by a miner. i metal, h handle.
const pickaxeArt = PixelArt([
  '..iiiii..',
  '.iiiiiii.',
  'ii..h..ii',
  'i...h...i',
  '....h....',
  '....h....',
  '....h....',
  '....h....',
  '....h....',
]);

/// A gem in a gem cave. o outline, b gem, l shine, d shade. Drawn in a
/// gem colour.
const gemArt = PixelArt([
  '..oooo..',
  '.olbbdo.',
  'olbbbbdo',
  'obbbbbdo',
  'obbbbddo',
  '.obbddo.',
  '..oddo..',
  '...oo...',
]);

/// The friendly mole. o outline, m fur, n nose, e eye, c claws.
const moleArt = PixelArt([
  '....oooooo....',
  '..oommmmmmoo..',
  '.ommmmmmmmmmo.',
  'ommemmmmmmemmo',
  'ommmmmnnmmmmmo',
  'ommmmmnnmmmmmo',
  'occmmmmmmmmcco',
  'occmmmmmmmmcco',
  '.oommmmmmmmoo.',
  '...oooooooo...',
]);

/// An exclamation mark: an event in the mine.
const eventIconArt = PixelArt([
  '....oo....',
  '...oooo...',
  '...oooo...',
  '...oooo...',
  '....oo....',
  '....oo....',
  '..........',
  '....oo....',
  '...oooo...',
  '....oo....',
]);

/// o outline, b bar, l highlight. Drawn with a slime colour's palette.
const barArt = PixelArt([
  '..oooooo..',
  '.ollllllo.',
  'obbbbbbbbo',
  'obbbbbbbbo',
  'oooooooooo',
]);

/// o outline, s stone, t dark stone, k inside, r, f and y fire from dark to
/// bright.
const furnaceArt = PixelArt([
  '......oooooooooo......',
  '......osssssssso......',
  '......ostsssssto......',
  '......osssssssso......',
  '..oooooooooooooooooo..',
  '..osssssssssssssssso..',
  '.osssstssssssssstssso.',
  '.osssssssssssssssssso.',
  '.ostsoooooooooooostso.',
  '.osssokkkkkkkkkkossso.',
  '.osssokkkkkkkkkkossso.',
  '.ostsokkrrrrrrkkostso.',
  '.osssokrryyyyrrkossso.',
  '.osssorryyyyyyrrossso.',
  '.osssorfyyyyyyfrossso.',
  '.ostsorffyyyyffrostso.',
  '.osssorrffffffrrossso.',
  '.osssoooooooooooossso.',
  '.osssssssssssssssssso.',
  '.ostsssstssssstssstso.',
  '.osssssssssssssssssso.',
  '.oooooooooooooooooooo.',
]);

const coinPalette = {
  'o': Color(0xFFA8740A),
  'y': Color(0xFFF2C230),
  'l': Color(0xFFFFF1A8),
};
