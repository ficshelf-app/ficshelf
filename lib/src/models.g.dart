// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FicMetadata _$FicMetadataFromJson(Map<String, dynamic> json) => FicMetadata(
      title: json['title'] as String,
      author: json['author'] as String,
      url: json['url'] as String,
      wordCount: (json['wordCount'] as num?)?.toInt(),
      chapterCount: (json['chapterCount'] as num?)?.toInt(),
      tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
      createdDate: json['createdDate'] as String?,
      updatedDate: json['updatedDate'] as String?,
      site: $enumDecode(_$SiteEnumMap, json['site']),
      status: json['status'] as String,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$FicMetadataToJson(FicMetadata instance) =>
    <String, dynamic>{
      'title': instance.title,
      'author': instance.author,
      'url': instance.url,
      'wordCount': instance.wordCount,
      'chapterCount': instance.chapterCount,
      'tags': instance.tags,
      'createdDate': instance.createdDate,
      'updatedDate': instance.updatedDate,
      'site': _$SiteEnumMap[instance.site]!,
      'status': instance.status,
      'description': instance.description,
    };

const _$SiteEnumMap = {
  Site.ao3: 'ao3',
  Site.fanfictionNet: 'fanfiction_net',
  Site.siye: 'siye',
};
