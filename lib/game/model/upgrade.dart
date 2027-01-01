import 'game_material.dart';
import 'ore.dart';
import 'slime_color.dart';

/// What gold can be spent on.
enum Upgrade { damage, attackSpeed, health, targets, maxEnemies }

/// Upgrades to the transmutationist, paid with materials at first and orbs
/// later.
enum TransmuteUpgrade { transmutingSpeed, nextOrb, circles, fewerMaterials }

/// Upgrades to the hero, paid with orbs.
enum HeroUpgrade { damage, health, gold, materials, fingerDamage, fingerSize }

/// Upgrades to the mine, paid with ore.
enum MiningUpgrade { miners, diggingSpeed, nextDepth, richVeins }

/// Upgrades to the hero bought in the mine, paid with ore. They give stats
/// the other hero upgrades do not.
enum MineHeroUpgrade { attackSpeed, criticalHits, regeneration }

/// What the blacksmith makes with bars: faster smelting and more forges, the
/// miners' pickaxe and lanterns, and the hero's weapon and armour.
enum SmithingUpgrade { smeltingSpeed, forges, pickaxe, lantern, weapon, armour }

enum Resource { material, orb, ore, bar }

/// An amount of one material, of orbs of one material, or of one ore.
class Cost {
  const Cost.material(GameMaterial this._material, this.amount)
    : resource = Resource.material,
      ore = null;

  const Cost.orbs(GameMaterial this._material, this.amount)
    : resource = Resource.orb,
      ore = null;

  const Cost.ore(Ore this.ore, this.amount)
    : resource = Resource.ore,
      _material = null;

  const Cost.bars(Ore this.ore, this.amount)
    : resource = Resource.bar,
      _material = null;

  final Resource resource;
  final GameMaterial? _material;

  /// The ore, for a cost in ore or bars. Null otherwise.
  final Ore? ore;
  final int amount;

  /// The material, or the material the orbs are made of. Only for costs in
  /// materials or orbs.
  GameMaterial get material => _material!;

  /// The colour of the material or orb.
  SlimeColor get color => material.color;

  @override
  bool operator ==(Object other) =>
      other is Cost &&
      other.resource == resource &&
      other._material == _material &&
      other.ore == ore &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(resource, _material, ore, amount);

  @override
  String toString() => switch (resource) {
    Resource.material => '$amount ${material.name}',
    Resource.orb => '$amount ${material.name} orbs',
    Resource.ore => '$amount ${ore!.name} ore',
    Resource.bar => '$amount ${ore!.name} bars',
  };
}

/// A price: one or more costs, paid together.
typedef Price = List<Cost>;
