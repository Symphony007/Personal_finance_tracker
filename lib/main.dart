import 'package:koshya/app/app.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const KoshyaApp());
}
