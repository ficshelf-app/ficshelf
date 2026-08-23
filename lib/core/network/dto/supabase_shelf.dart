import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supabase_shelf.freezed.dart';
part 'supabase_shelf.g.dart';

@freezed
abstract class SupabaseShelf with _$SupabaseShelf {
  const SupabaseShelf._();

  const factory SupabaseShelf({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String name,
    String? color,
    String? description,
    String? icon,
    @JsonKey(name: 'created_at', fromJson: nullableDateTimeFromJson, toJson: nullableDateTimeToJson)
    DateTime? createdAt,
    @JsonKey(name: 'updated_at', fromJson: nullableDateTimeFromJson, toJson: nullableDateTimeToJson)
    DateTime? updatedAt,
    @JsonKey(name: 'modified_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime modifiedAt,
    @JsonKey(name: 'is_deleted', defaultValue: false) required bool isDeleted,
  }) = _SupabaseShelf;

  factory SupabaseShelf.fromJson(Map<String, dynamic> json) => _$SupabaseShelfFromJson(json);

  static SupabaseShelf fromShelf(Shelf shelf, String userId) {
    return SupabaseShelf(
      id: shelf.id,
      userId: userId,
      name: shelf.name,
      color: shelf.color,
      description: shelf.description,
      icon: shelf.icon,
      createdAt: shelf.createdAt,
      updatedAt: shelf.updatedAt,
      modifiedAt: shelf.modifiedAt,
      isDeleted: shelf.isDeleted,
    );
  }

  Shelf toShelf() {
    return Shelf(
      id: id,
      name: name,
      color: color,
      description: description,
      icon: icon,
      createdAt: createdAt ?? modifiedAt,
      updatedAt: updatedAt,
      modifiedAt: modifiedAt,
      isDeleted: isDeleted,
    );
  }
}
