// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spike_database.dart';

// ignore_for_file: type=lint
class $SpikeItemsTable extends SpikeItems
    with TableInfo<$SpikeItemsTable, SpikeItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpikeItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _textContentMeta = const VerificationMeta(
    'textContent',
  );
  @override
  late final GeneratedColumn<String> textContent = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, textContent, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spike_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpikeItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('text')) {
      context.handle(
        _textContentMeta,
        textContent.isAcceptableOrUnknown(data['text']!, _textContentMeta),
      );
    } else if (isInserting) {
      context.missing(_textContentMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpikeItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpikeItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      textContent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SpikeItemsTable createAlias(String alias) {
    return $SpikeItemsTable(attachedDatabase, alias);
  }
}

class SpikeItem extends DataClass implements Insertable<SpikeItem> {
  final int id;
  final String textContent;
  final String createdAt;
  const SpikeItem({
    required this.id,
    required this.textContent,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['text'] = Variable<String>(textContent);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  SpikeItemsCompanion toCompanion(bool nullToAbsent) {
    return SpikeItemsCompanion(
      id: Value(id),
      textContent: Value(textContent),
      createdAt: Value(createdAt),
    );
  }

  factory SpikeItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpikeItem(
      id: serializer.fromJson<int>(json['id']),
      textContent: serializer.fromJson<String>(json['textContent']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'textContent': serializer.toJson<String>(textContent),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  SpikeItem copyWith({int? id, String? textContent, String? createdAt}) =>
      SpikeItem(
        id: id ?? this.id,
        textContent: textContent ?? this.textContent,
        createdAt: createdAt ?? this.createdAt,
      );
  SpikeItem copyWithCompanion(SpikeItemsCompanion data) {
    return SpikeItem(
      id: data.id.present ? data.id.value : this.id,
      textContent: data.textContent.present
          ? data.textContent.value
          : this.textContent,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpikeItem(')
          ..write('id: $id, ')
          ..write('textContent: $textContent, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, textContent, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpikeItem &&
          other.id == this.id &&
          other.textContent == this.textContent &&
          other.createdAt == this.createdAt);
}

class SpikeItemsCompanion extends UpdateCompanion<SpikeItem> {
  final Value<int> id;
  final Value<String> textContent;
  final Value<String> createdAt;
  const SpikeItemsCompanion({
    this.id = const Value.absent(),
    this.textContent = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SpikeItemsCompanion.insert({
    this.id = const Value.absent(),
    required String textContent,
    required String createdAt,
  }) : textContent = Value(textContent),
       createdAt = Value(createdAt);
  static Insertable<SpikeItem> custom({
    Expression<int>? id,
    Expression<String>? textContent,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (textContent != null) 'text': textContent,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SpikeItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? textContent,
    Value<String>? createdAt,
  }) {
    return SpikeItemsCompanion(
      id: id ?? this.id,
      textContent: textContent ?? this.textContent,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (textContent.present) {
      map['text'] = Variable<String>(textContent.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpikeItemsCompanion(')
          ..write('id: $id, ')
          ..write('textContent: $textContent, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$SpikeDatabase extends GeneratedDatabase {
  _$SpikeDatabase(QueryExecutor e) : super(e);
  $SpikeDatabaseManager get managers => $SpikeDatabaseManager(this);
  late final $SpikeItemsTable spikeItems = $SpikeItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [spikeItems];
}

typedef $$SpikeItemsTableCreateCompanionBuilder = SpikeItemsCompanion Function({
  Value<int> id,
  required String textContent,
  required String createdAt,
});
typedef $$SpikeItemsTableUpdateCompanionBuilder = SpikeItemsCompanion Function({
  Value<int> id,
  Value<String> textContent,
  Value<String> createdAt,
});

class $$SpikeItemsTableFilterComposer
    extends Composer<_$SpikeDatabase, $SpikeItemsTable> {
  $$SpikeItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textContent => $composableBuilder(
    column: $table.textContent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpikeItemsTableOrderingComposer
    extends Composer<_$SpikeDatabase, $SpikeItemsTable> {
  $$SpikeItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textContent => $composableBuilder(
    column: $table.textContent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpikeItemsTableAnnotationComposer
    extends Composer<_$SpikeDatabase, $SpikeItemsTable> {
  $$SpikeItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get textContent => $composableBuilder(
    column: $table.textContent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SpikeItemsTableTableManager
    extends
        RootTableManager<
          _$SpikeDatabase,
          $SpikeItemsTable,
          SpikeItem,
          $$SpikeItemsTableFilterComposer,
          $$SpikeItemsTableOrderingComposer,
          $$SpikeItemsTableAnnotationComposer,
          $$SpikeItemsTableCreateCompanionBuilder,
          $$SpikeItemsTableUpdateCompanionBuilder,
          (
            SpikeItem,
            BaseReferences<_$SpikeDatabase, $SpikeItemsTable, SpikeItem>,
          ),
          SpikeItem,
          PrefetchHooks Function()
        > {
  $$SpikeItemsTableTableManager(_$SpikeDatabase db, $SpikeItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpikeItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpikeItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpikeItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> textContent = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
              }) => SpikeItemsCompanion(
                id: id,
                textContent: textContent,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String textContent,
                required String createdAt,
              }) => SpikeItemsCompanion.insert(
                id: id,
                textContent: textContent,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpikeItemsTable, SpikeItem>(table),
                  BaseReferences<_$SpikeDatabase, $SpikeItemsTable, SpikeItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpikeItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$SpikeDatabase,
      $SpikeItemsTable,
      SpikeItem,
      $$SpikeItemsTableFilterComposer,
      $$SpikeItemsTableOrderingComposer,
      $$SpikeItemsTableAnnotationComposer,
      $$SpikeItemsTableCreateCompanionBuilder,
      $$SpikeItemsTableUpdateCompanionBuilder,
      (SpikeItem, BaseReferences<_$SpikeDatabase, $SpikeItemsTable, SpikeItem>),
      SpikeItem,
      PrefetchHooks Function()
    >;

class $SpikeDatabaseManager {
  final _$SpikeDatabase _db;
  $SpikeDatabaseManager(this._db);
  $$SpikeItemsTableTableManager get spikeItems =>
      $$SpikeItemsTableTableManager(_db, _db.spikeItems);
}
