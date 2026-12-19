import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'transaction feature files depend only on the CategorySuggester interface',
    () {
      final dir = Directory('lib/features/transactions');
      expect(dir.existsSync(), isTrue);

      final dartFiles = dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList();
      expect(dartFiles, isNotEmpty);

      final forbidden = RegExp(
        r'\b(KeywordCategorySuggester|Vocabulary|vocabulary\.json)\b',
        caseSensitive: false,
      );

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        expect(
          forbidden.hasMatch(content),
          isFalse,
          reason:
              '${file.path} must use only the CategorySuggester interface, '
              'not the concrete keyword implementation or vocabulary.',
        );
      }
    },
  );
}
