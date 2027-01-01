import 'game_material.dart';
import 'slime_color.dart';

/// What gold can be spent on.
enum Upgrade { damage, attackSpeed, health, targets, maxEnemies }

/// Upgrades to the transmutationist, paid with materials at first and orbs
/// later.
enum TransmuteUpgrade { transmutingSpeed, nextColour, circles, fewerMaterials }

/// Upgrades to the hero, paid with orbs.
enum HeroUpgrade { damage, health, gold, materials, fingerDamage, fingerSize }

enum Resource { material, orb }

/// An amount of one material, or of orbs of one material.
class Cost {
  const Cost.material(this.material, this.amount)
    : resource = Resource.material;

  const Cost.orbs(this.material, this.amount) : resource = Resource.orb;

  final Resource resource;

  /// The material, or the material the orbs are made of.
  final GameMaterial material;
  final int amount;

  /// The colour of the material or orb.
  SlimeColor get color => material.color;

  @override
  bool operator ==(Object other) =>
      other is Cost &&
      other.resource == resource &&
      other.material == material &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(resource, material, amount);

  @override
  String toString() =>
      '$amount ${material.name}${resource == Resource.orb ? ' orbs' : ''}';
}

/// A price: one or more costs, paid together.
typedef Price = List<Cost>;
