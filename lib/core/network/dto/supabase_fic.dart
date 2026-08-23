import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supabase_fic.freezed.dart';
part 'supabase_fic.g.dart';

@freezed
abstract class SupabaseFic with _$SupabaseFic {
  const SupabaseFic._();

  const factory SupabaseFic({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String title,
    required String author,
    required int words,
    String? source,
    String? description,
    int? chapters,
    required String status,
    @JsonKey(name: 'read_status') required String readStatus,
    @JsonKey(name: 'read_chapter') int? readChapter,
    int? rating,
    String? review,
    required String tags,
    @JsonKey(name: 'created_at', fromJson: nullableDateTimeFromJson, toJson: nullableDateTimeToJson)
    DateTime? createdAt,
    @JsonKey(name: 'updated_at', fromJson: nullableDateTimeFromJson, toJson: nullableDateTimeToJson)
    DateTime? updatedAt,
    @JsonKey(name: 'added_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime addedAt,
    @JsonKey(
      name: 'finished_at',
      fromJson: nullableDateTimeFromJson,
      toJson: nullableDateTimeToJson,
    )
    DateTime? finishedAt,
    @JsonKey(name: 'modified_at', fromJson: dateTimeFromJson, toJson: dateTimeToJson)
    required DateTime modifiedAt,
    @JsonKey(name: 'is_deleted') required bool isDeleted,
  }) = _SupabaseFic;

  factory SupabaseFic.fromJson(Map<String, dynamic> json) => _$SupabaseFicFromJson(json);

  static SupabaseFic fromFic(Fic fic, String userId) {
    return SupabaseFic(
      id: fic.id,
      userId: userId,
      title: fic.title,
      author: fic.author,
      words: fic.words,
      source: fic.source,
      description: fic.description,
      chapters: fic.chapters,
      status: fic.status.value,
      readStatus: fic.readStatus.value,
      readChapter: fic.readChapter,
      rating: fic.rating,
      review: fic.review,
      tags: fic.tags,
      createdAt: fic.createdAt,
      updatedAt: fic.updatedAt,
      addedAt: fic.addedAt,
      finishedAt: fic.finishedAt,
      modifiedAt: fic.modifiedAt,
      isDeleted: fic.isDeleted,
    );
  }

  Fic toFic() {
    return Fic(
      id: id,
      title: title,
      author: author,
      words: words,
      source: source,
      description: description,
      chapters: chapters,
      status: .fromValue(status),
      readStatus: .fromValue(readStatus),
      readChapter: readChapter,
      rating: rating,
      review: review,
      tags: tags,
      createdAt: createdAt,
      updatedAt: updatedAt,
      addedAt: addedAt,
      finishedAt: finishedAt,
      modifiedAt: modifiedAt,
      isDeleted: isDeleted,
    );
  }
}
