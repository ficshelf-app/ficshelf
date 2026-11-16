import 'package:drift/drift.dart';

@DataClassName('MilestoneUnlock', companion: 'MilestoneUnlockCompanion')
class MilestoneUnlocks extends Table {
  @JsonKey('milestone_id')
  TextColumn get milestoneId => text()();
  @JsonKey('unlocked_at')
  DateTimeColumn get unlockedAt => dateTime()();
  @JsonKey('seen_at')
  DateTimeColumn get seenAt => dateTime().nullable()();
  @JsonKey('modified_at')
  DateTimeColumn get modifiedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {milestoneId};
}
