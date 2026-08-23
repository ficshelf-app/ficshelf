import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supabase_fic_shelf.freezed.dart';
part 'supabase_fic_shelf.g.dart';

@freezed
abstract class SupabaseFicShelf with _$SupabaseFicShelf {
  const SupabaseFicShelf._();

  const factory SupabaseFicShelf({
    @JsonKey(name: 'fic_id') required String ficId,
    @JsonKey(name: 'shelf_id') required String shelfId,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'modified_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime modifiedAt,
    @JsonKey(name: 'is_deleted', defaultValue: false) required bool isDeleted,
  }) = _SupabaseFicShelf;

  factory SupabaseFicShelf.fromJson(Map<String, dynamic> json) => _$SupabaseFicShelfFromJson(json);

  static SupabaseFicShelf fromFicShelf(FicShelf ficShelf, String userId) {
    return SupabaseFicShelf(
      ficId: ficShelf.ficId,
      shelfId: ficShelf.shelfId,
      userId: userId,
      modifiedAt: ficShelf.modifiedAt,
      isDeleted: ficShelf.isDeleted,
    );
  }

  FicShelf toFicShelf() {
    return FicShelf(ficId: ficId, shelfId: shelfId, modifiedAt: modifiedAt, isDeleted: isDeleted);
  }
}
