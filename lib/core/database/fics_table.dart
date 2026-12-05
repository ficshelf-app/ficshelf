import 'package:drift/drift.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:uuid/uuid.dart';

class Fics extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get title => text()();
  TextColumn get author => text()();
  IntColumn get words => integer()();
  TextColumn get source => text().unique().nullable()();
  TextColumn get description => text().nullable()();
  IntColumn get chapters => integer().nullable()();
  TextColumn get status => textEnum<FicStatus>()();
  @JsonKey('read_status')
  TextColumn get readStatus => textEnum<ReadStatus>()();
  @JsonKey('read_chapter')
  IntColumn get readChapter => integer().nullable()();
  IntColumn get rating => integer().nullable()();
  TextColumn get review => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get pairings => text().withDefault(const Constant('[]'))();
  TextColumn get fandoms => text().withDefault(const Constant('[]'))();
  TextColumn get characters => text().withDefault(const Constant('[]'))();
  @JsonKey('created_at')
  DateTimeColumn get createdAt => dateTime().nullable()();
  @JsonKey('updated_at')
  DateTimeColumn get updatedAt => dateTime().nullable()();
  @JsonKey('added_at')
  DateTimeColumn get addedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  @JsonKey('finished_at')
  DateTimeColumn get finishedAt => dateTime().nullable()();
  @JsonKey('modified_at')
  DateTimeColumn get modifiedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  @JsonKey('is_deleted')
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
