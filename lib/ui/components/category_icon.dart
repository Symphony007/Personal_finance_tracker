import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Maps a domain `iconKey` (`kCategoryIconKeys`) to a crisp Lucide 300 icon.
///
/// Falls back to [LucideIcons300.tag] for null or unrecognised keys.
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
