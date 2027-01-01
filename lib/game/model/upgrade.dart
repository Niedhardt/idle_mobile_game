import 'slime_color.dart';

/// What gold can be spent on.
enum Upgrade { damage, attackSpeed, health, targets, maxEnemies }

/// Upgrades to the blacksmith, paid with gel at first and bars later.
enum BlacksmithUpgrade { smeltingSpeed, nextBar, furnaces }

/// Upgrades to the hero, paid with bars.
enum HeroUpgrade { damage, health, gold, gel, fingerDamage, fingerSize }

enum Resource { gel, bar }

/// A price in gel or bars of one colour.
class Cost {
  const Cost(this.resource, this.color, this.amount);

  const Cost.gel(SlimeColor color, int amount)
    : this(Resource.gel, color, amount);

  const Cost.bars(SlimeColor color, int amount)
    : this(Resource.bar, color, amount);

  final Resource resource;
  final SlimeColor color;
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is Cost &&
      other.resource == resource &&
      other.color == color &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(resource, color, amount);

  @override
  String toString() => '$amount ${color.name} ${resource.name}';
}
