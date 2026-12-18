import 'package:koshya/domain/suggester/suggester.dart';

/// Callback that reads a bundled text asset by asset key path.
typedef StringAssetReader = Future<String> Function(String assetPath);

/// Default Flutter asset path for the built-in category suggester vocabulary.
const String kDefaultVocabularyAssetPath = 'assets/data/vocabulary.json';

/// Loads and parses [Vocabulary] from an asset string reader in `lib/data/`.
Future<Vocabulary> loadVocabularyFromAsset(
  StringAssetReader readAssetString, {
  String assetPath = kDefaultVocabularyAssetPath,
}) async {
  final source = await readAssetString(assetPath);
  return Vocabulary.parseJson(source);
}
