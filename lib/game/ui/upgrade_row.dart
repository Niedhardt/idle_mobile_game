import 'package:flutter/widgets.dart';

import '../format.dart';
import '../model/upgrade.dart';
import 'popup.dart';
import 'resources_popup.dart';

/// A heading above a list of upgrades.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: FitText(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// An upgrade paid with materials, orbs or ore: its level, what it gives now
/// and next, and a button showing the price.
class UpgradeRow extends StatelessWidget {
  const UpgradeRow({
    super.key,
    required this.buttonKey,
    required this.name,
    required this.level,
    required this.now,
    required this.next,
    required this.cost,
    required this.canPay,
    required this.onBuy,
  });

  final String buttonKey;
  final String name;
  final int level;
  final String now;

  /// Null at the highest level.
  final String? next;
  final Price? cost;
  final bool canPay;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final cost = this.cost;
    return PopupRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  '$name  ·  Lv $level',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                FitText(
                  next == null ? now : '$now  »  $next',
                  style: const TextStyle(color: softInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          PixelButton(
            key: ValueKey(buttonKey),
            label: cost == null ? 'Max' : formatAmount(cost.last.amount),
            icon: cost == null ? null : _priceStart(cost),
            width: cost != null && cost.length > 1 ? 112 : 84,
            onTap: canPay ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

/// The icon of one cost in a price.
Widget costIcon(Cost cost) => switch (cost.resource) {
  Resource.material => materialIcon(cost.material, pixel: 2),
  Resource.orb => orbIcon(cost.material, pixel: 2),
  Resource.ore => oreIcon(cost.ore!, pixel: 2),
  Resource.bar => barIcon(cost.ore!, pixel: 2),
};

/// Everything on a price button before its last amount: the icons and
/// amounts of the other costs, then the last cost's icon. For example the
/// blue gel orb icon, 10, the green wing orb icon, and then the label 2.
Widget _priceStart(Price price) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final cost in price.take(price.length - 1)) ...[
      costIcon(cost),
      const SizedBox(width: 3),
      Text(
        formatAmount(cost.amount),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(width: 6),
    ],
    costIcon(price.last),
  ],
);
