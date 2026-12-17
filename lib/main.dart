import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const KoshyaApp());
}

/// Root widget for Koshya.
class KoshyaApp extends StatelessWidget {
  const KoshyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Koshya',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('Koshya'))),
    );
  }
}
