import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/fics_table.dart';

enum RefreshUpdate { newChapters, completed }

@DataClassName('FicRefreshState', companion: 'FicRefreshStateCompanion')
class FicRefreshStates extends Table {
  TextColumn get ficId => text().references(Fics, #id, onDelete: .cascade)();
  DateTimeColumn get lastCheckedAt => dateTime().nullable()();
  DateTimeColumn get nextCheckAt => dateTime().nullable()();
  IntColumn get consecutiveFailures => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  TextColumn get unseenUpdate => textEnum<RefreshUpdate>().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {ficId};
}
