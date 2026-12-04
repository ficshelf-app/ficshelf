import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('Shelf', companion: 'ShelfCompanion')
class Shelves extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get name => text()();
  TextColumn get color => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get icon => text().nullable()();
  @JsonKey('created_at')
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  @JsonKey('updated_at')
  DateTimeColumn get updatedAt => dateTime().nullable()();
  @JsonKey('modified_at')
  DateTimeColumn get modifiedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  @JsonKey('is_deleted')
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FicShelf', companion: 'FicShelfCompanion')
class FicShelves extends Table {
  @JsonKey('fic_id')
  TextColumn get ficId => text()();
  @JsonKey('shelf_id')
  TextColumn get shelfId => text()();
  @JsonKey('modified_at')
  DateTimeColumn get modifiedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  @JsonKey('is_deleted')
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {ficId, shelfId};
}
