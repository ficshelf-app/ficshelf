import 'package:drift/drift.dart';

@DataClassName('MilestoneUnlock', companion: 'MilestoneUnlockCompanion')
class MilestoneUnlocks extends Table {
  TextColumn get milestoneId => text()();
  DateTimeColumn get unlockedAt => dateTime()();
  DateTimeColumn get seenAt => dateTime().nullable()();
  DateTimeColumn get modifiedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {milestoneId};
}
