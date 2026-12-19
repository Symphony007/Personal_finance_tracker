import 'package:koshya/domain/appearance.dart';

/// Persistence interface for the user's [KAppearanceMode] preference.
abstract interface class AppearanceRepository {
  Future<KAppearanceMode> load();
  Future<void> save(KAppearanceMode mode);
}
