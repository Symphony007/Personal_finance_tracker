import 'package:koshya/ui/components/k_icon.dart';
import 'package:material_ui/material_ui.dart';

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
