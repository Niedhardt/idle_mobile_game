import 'game_material.dart';
import 'slime_color.dart';

/// What gold can be spent on.
enum Upgrade { damage, attackSpeed, health, targets, maxEnemies }

/// Upgrades to the transmutationist, paid with materials at first and bars
/// later.
enum TransmuteUpgrade { transmutingSpeed, nextBar, circles }

/// Upgrades to the hero, paid with bars.
enum HeroUpgrade { damage, health, gold, materials, fingerDamage, fingerSize }

enum Resource { material, bar }

/// A price in one material, or in bars of one colour.
class Cost {
  const Cost.material(GameMaterial this.material, this.amount)
    : resource = Resource.material,
      barColor = null;

  const Cost.bars(SlimeColor this.barColor, this.amount)
    : resource = Resource.bar,
      material = null;

  final Resource resource;

  /// The material, when [resource] is a material.
  final GameMaterial? material;

  /// The colour of bar, when [resource] is bars.
  final SlimeColor? barColor;
  final int amount;

  /// The colour of the material or bar.
  SlimeColor get color => material?.color ?? barColor!;

  @override
  bool operator ==(Object other) =>
      other is Cost &&
      other.resource == resource &&
      other.material == material &&
      other.barColor == barColor &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(resource, material, barColor, amount);

  @override
  String toString() => '$amount ${material?.name ?? '${barColor!.name} bars'}';
}
