import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supabase_purged_fic.freezed.dart';
part 'supabase_purged_fic.g.dart';

@freezed
abstract class SupabasePurgedFic with _$SupabasePurgedFic {
  const factory({
    @JsonKey(name: 'fic_id') required String ficId,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'purged_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime purgedAt,
  }) = _SupabasePurgedFic;
  const new _();

  factory fromJson(Map<String, dynamic> json) => _$SupabasePurgedFicFromJson(json);

  static SupabasePurgedFic fromPurgedFic(PurgedFic purged, String userId) {
    return SupabasePurgedFic(ficId: purged.ficId, userId: userId, purgedAt: purged.purgedAt);
  }

  PurgedFic toPurgedFic() => PurgedFic(ficId: ficId, purgedAt: purgedAt);
}
