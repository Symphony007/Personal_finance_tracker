import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/domain/appearance.dart';

/// In-memory [AppearanceRepository] used by `main_preview.dart` and tests.
class InMemoryAppearanceRepository implements AppearanceRepository {
  InMemoryAppearanceRepository({KAppearanceMode initial = KAppearanceMode.dark})
    : _mode = initial;

  KAppearanceMode _mode;

  @override
  Future<KAppearanceMode> load() async => _mode;

  @override
  Future<void> save(KAppearanceMode mode) async {
    _mode = mode;
  }
}
