import 'package:drift/drift.dart';

@DataClassName('PurgedFic', companion: 'PurgedFicCompanion')
class PurgedFics extends Table {
  @JsonKey('fic_id')
  TextColumn get ficId => text()();
  @JsonKey('purged_at')
  DateTimeColumn get purgedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();

  @override
  Set<Column<Object>> get primaryKey => {ficId};
}
