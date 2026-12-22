import 'package:koshya/ui/components/k_icon.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Legacy Lucide lookup retained temporarily until all callers switch to
/// [buildCategoryIcon] / [KIcon] during the v5 component and screen commits.
IconData iconForCategoryKey(String? iconKey) {
  return switch (iconKey) {
    'utensils' => LucideIcons300.utensils,
    'shopping-basket' => LucideIcons300.shoppingBasket,
    'car' => LucideIcons300.car,
    'fuel' => LucideIcons300.fuel,
    'receipt' => LucideIcons300.receipt,
    'home' => LucideIcons300.home,
    'shopping-bag' => LucideIcons300.shoppingBag,
    'film' => LucideIcons300.film,
    'heart-pulse' => LucideIcons300.heartPulse,
    'graduation-cap' => LucideIcons300.graduationCap,
    'plane' => LucideIcons300.plane,
    'sparkles' => LucideIcons300.sparkles,
    'repeat' => LucideIcons300.repeat,
    'gift' => LucideIcons300.gift,
    'hand-heart' => LucideIcons300.handHeart,
    'wrench' => LucideIcons300.wrench,
    'percent' => LucideIcons300.percent,
    'briefcase' => LucideIcons300.briefcase,
    'laptop' => LucideIcons300.laptop,
    'landmark' => LucideIcons300.landmark,
    'coffee' => LucideIcons300.coffee,
    'train' => LucideIcons300.train,
    'coins' => LucideIcons300.coins,
    'wallet' => LucideIcons300.wallet,
    'tag' => LucideIcons300.tag,
    _ => LucideIcons300.tag,
  };
}

/// Returns the ported TSX icon name matching a domain `iconKey` (or optional
/// category [name]), falling back to `'tag'` for null or unknown keys.
String iconNameForCategoryKey(String? iconKey, {String? name}) {
  return kIconNameForCategory(name: name, iconKey: iconKey);
}

/// Renders a [KIcon] for a domain `iconKey` (or category [name]).
Widget buildCategoryIcon(
  String? iconKey, {
  String? name,
  double size = 20,
  Color? color,
  double strokeWidth = 1.75,
}) {
  return KIcon(
    kIconNameForCategory(name: name, iconKey: iconKey),
    size: size,
    color: color,
    strokeWidth: strokeWidth,
  );
}
