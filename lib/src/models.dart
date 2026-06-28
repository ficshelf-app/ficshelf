import 'package:json_annotation/json_annotation.dart';

part 'models.g.dart';

enum Site {
  @JsonValue('ao3')
  ao3,

  @JsonValue('ffn')
  ffn,

  @JsonValue('siye')
  siye,
}

@JsonSerializable()
class FicMetadata {
  final String title;
  final String author;
  final String url;
  final String source;
  final int? wordCount;
  final int? chapterCount;
  final List<String> tags;
  final String? createdDate;
  final String? updatedDate;
  final Site site;
  final String status;
  final String? description;

  const FicMetadata({
    required this.title,
    required this.author,
    required this.url,
    required this.source,
    this.wordCount,
    this.chapterCount,
    required this.tags,
    this.createdDate,
    this.updatedDate,
    required this.site,
    required this.status,
    this.description,
  });

  factory FicMetadata.fromJson(Map<String, dynamic> json) =>
      _$FicMetadataFromJson(json);

  Map<String, dynamic> toJson() => _$FicMetadataToJson(this);
}
