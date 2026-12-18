import 'package:drift/drift.dart';

part 'spike_database.g.dart';

/// Throwaway table for Phase 1 Step 5a encrypted database spike.
class SpikeItems extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get textContent => text().named('text')();

  TextColumn get createdAt => text().named('created_at')();
}

@DriftDatabase(tables: [SpikeItems])
class SpikeDatabase extends _$SpikeDatabase {
  SpikeDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  Future<int> addEntry(String text, String createdAt) {
    return into(spikeItems).insert(
      SpikeItemsCompanion.insert(textContent: text, createdAt: createdAt),
    );
  }

  Future<List<SpikeItem>> readAllEntries() {
    return (select(
      spikeItems,
    )..orderBy([(row) => OrderingTerm.desc(row.id)])).get();
  }
}
