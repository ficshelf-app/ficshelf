import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supabase_milestone_unlock.freezed.dart';
part 'supabase_milestone_unlock.g.dart';

@freezed
abstract class SupabaseMilestoneUnlock with _$SupabaseMilestoneUnlock {
  const factory({
    @JsonKey(name: 'milestone_id') required String milestoneId,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'unlocked_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime unlockedAt,
    @JsonKey(name: 'modified_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime modifiedAt,
    @JsonKey(name: 'seen_at', fromJson: nullableDateTimeFromJson, toJson: nullableDateTimeToJson)
    DateTime? seenAt,
  }) = _SupabaseMilestoneUnlock;
  const new _();

  factory fromJson(Map<String, dynamic> json) => _$SupabaseMilestoneUnlockFromJson(json);

  static SupabaseMilestoneUnlock fromUnlock(MilestoneUnlock unlock, String userId) {
    return SupabaseMilestoneUnlock(
      milestoneId: unlock.milestoneId,
      userId: userId,
      unlockedAt: unlock.unlockedAt,
      seenAt: unlock.seenAt,
      modifiedAt: unlock.modifiedAt,
    );
  }

  MilestoneUnlock toUnlock() {
    return MilestoneUnlock(
      milestoneId: milestoneId,
      unlockedAt: unlockedAt,
      seenAt: seenAt,
      modifiedAt: modifiedAt,
    );
  }
}
