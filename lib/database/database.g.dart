// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $FicsTable extends Fics with TableInfo<$FicsTable, Fic> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FicsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wordsMeta = const VerificationMeta('words');
  @override
  late final GeneratedColumn<int> words = GeneratedColumn<int>(
    'words',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chaptersMeta = const VerificationMeta(
    'chapters',
  );
  @override
  late final GeneratedColumn<int> chapters = GeneratedColumn<int>(
    'chapters',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FicStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FicStatus>($FicsTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<ReadStatus, String> readStatus =
      GeneratedColumn<String>(
        'read_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ReadStatus>($FicsTable.$converterreadStatus);
  static const VerificationMeta _readChapterMeta = const VerificationMeta(
    'readChapter',
  );
  @override
  late final GeneratedColumn<int> readChapter = GeneratedColumn<int>(
    'read_chapter',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewMeta = const VerificationMeta('review');
  @override
  late final GeneratedColumn<String> review = GeneratedColumn<String>(
    'review',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modifiedAtMeta = const VerificationMeta(
    'modifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> modifiedAt = GeneratedColumn<DateTime>(
    'modified_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now(),
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    author,
    words,
    source,
    description,
    chapters,
    status,
    readStatus,
    readChapter,
    rating,
    review,
    tags,
    createdAt,
    updatedAt,
    addedAt,
    finishedAt,
    modifiedAt,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fics';
  @override
  VerificationContext validateIntegrity(
    Insertable<Fic> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    } else if (isInserting) {
      context.missing(_authorMeta);
    }
    if (data.containsKey('words')) {
      context.handle(
        _wordsMeta,
        words.isAcceptableOrUnknown(data['words']!, _wordsMeta),
      );
    } else if (isInserting) {
      context.missing(_wordsMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('chapters')) {
      context.handle(
        _chaptersMeta,
        chapters.isAcceptableOrUnknown(data['chapters']!, _chaptersMeta),
      );
    }
    if (data.containsKey('read_chapter')) {
      context.handle(
        _readChapterMeta,
        readChapter.isAcceptableOrUnknown(
          data['read_chapter']!,
          _readChapterMeta,
        ),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('review')) {
      context.handle(
        _reviewMeta,
        review.isAcceptableOrUnknown(data['review']!, _reviewMeta),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('modified_at')) {
      context.handle(
        _modifiedAtMeta,
        modifiedAt.isAcceptableOrUnknown(data['modified_at']!, _modifiedAtMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Fic map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Fic(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      words: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}words'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      chapters: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapters'],
      ),
      status: $FicsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      readStatus: $FicsTable.$converterreadStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}read_status'],
        )!,
      ),
      readChapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_chapter'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      review: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review'],
      ),
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      modifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}modified_at'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $FicsTable createAlias(String alias) {
    return $FicsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FicStatus, String, String> $converterstatus =
      const EnumNameConverter<FicStatus>(FicStatus.values);
  static JsonTypeConverter2<ReadStatus, String, String> $converterreadStatus =
      const EnumNameConverter<ReadStatus>(ReadStatus.values);
}

class Fic extends DataClass implements Insertable<Fic> {
  final String id;
  final String title;
  final String author;
  final int words;
  final String? source;
  final String? description;
  final int? chapters;
  final FicStatus status;
  final ReadStatus readStatus;
  final int? readChapter;
  final int? rating;
  final String? review;
  final String tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime addedAt;
  final DateTime? finishedAt;
  final DateTime modifiedAt;
  final bool isDeleted;
  const Fic({
    required this.id,
    required this.title,
    required this.author,
    required this.words,
    this.source,
    this.description,
    this.chapters,
    required this.status,
    required this.readStatus,
    this.readChapter,
    this.rating,
    this.review,
    required this.tags,
    this.createdAt,
    this.updatedAt,
    required this.addedAt,
    this.finishedAt,
    required this.modifiedAt,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    map['words'] = Variable<int>(words);
    if (!nullToAbsent || source != null) {
      map['source'] = Variable<String>(source);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || chapters != null) {
      map['chapters'] = Variable<int>(chapters);
    }
    {
      map['status'] = Variable<String>(
        $FicsTable.$converterstatus.toSql(status),
      );
    }
    {
      map['read_status'] = Variable<String>(
        $FicsTable.$converterreadStatus.toSql(readStatus),
      );
    }
    if (!nullToAbsent || readChapter != null) {
      map['read_chapter'] = Variable<int>(readChapter);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || review != null) {
      map['review'] = Variable<String>(review);
    }
    map['tags'] = Variable<String>(tags);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['modified_at'] = Variable<DateTime>(modifiedAt);
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  FicsCompanion toCompanion(bool nullToAbsent) {
    return FicsCompanion(
      id: Value(id),
      title: Value(title),
      author: Value(author),
      words: Value(words),
      source: source == null && nullToAbsent
          ? const Value.absent()
          : Value(source),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      chapters: chapters == null && nullToAbsent
          ? const Value.absent()
          : Value(chapters),
      status: Value(status),
      readStatus: Value(readStatus),
      readChapter: readChapter == null && nullToAbsent
          ? const Value.absent()
          : Value(readChapter),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      review: review == null && nullToAbsent
          ? const Value.absent()
          : Value(review),
      tags: Value(tags),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      addedAt: Value(addedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      modifiedAt: Value(modifiedAt),
      isDeleted: Value(isDeleted),
    );
  }

  factory Fic.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Fic(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      words: serializer.fromJson<int>(json['words']),
      source: serializer.fromJson<String?>(json['source']),
      description: serializer.fromJson<String?>(json['description']),
      chapters: serializer.fromJson<int?>(json['chapters']),
      status: $FicsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      readStatus: $FicsTable.$converterreadStatus.fromJson(
        serializer.fromJson<String>(json['read_status']),
      ),
      readChapter: serializer.fromJson<int?>(json['read_chapter']),
      rating: serializer.fromJson<int?>(json['rating']),
      review: serializer.fromJson<String?>(json['review']),
      tags: serializer.fromJson<String>(json['tags']),
      createdAt: serializer.fromJson<DateTime?>(json['created_at']),
      updatedAt: serializer.fromJson<DateTime?>(json['updated_at']),
      addedAt: serializer.fromJson<DateTime>(json['added_at']),
      finishedAt: serializer.fromJson<DateTime?>(json['finished_at']),
      modifiedAt: serializer.fromJson<DateTime>(json['modified_at']),
      isDeleted: serializer.fromJson<bool>(json['is_deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'words': serializer.toJson<int>(words),
      'source': serializer.toJson<String?>(source),
      'description': serializer.toJson<String?>(description),
      'chapters': serializer.toJson<int?>(chapters),
      'status': serializer.toJson<String>(
        $FicsTable.$converterstatus.toJson(status),
      ),
      'read_status': serializer.toJson<String>(
        $FicsTable.$converterreadStatus.toJson(readStatus),
      ),
      'read_chapter': serializer.toJson<int?>(readChapter),
      'rating': serializer.toJson<int?>(rating),
      'review': serializer.toJson<String?>(review),
      'tags': serializer.toJson<String>(tags),
      'created_at': serializer.toJson<DateTime?>(createdAt),
      'updated_at': serializer.toJson<DateTime?>(updatedAt),
      'added_at': serializer.toJson<DateTime>(addedAt),
      'finished_at': serializer.toJson<DateTime?>(finishedAt),
      'modified_at': serializer.toJson<DateTime>(modifiedAt),
      'is_deleted': serializer.toJson<bool>(isDeleted),
    };
  }

  Fic copyWith({
    String? id,
    String? title,
    String? author,
    int? words,
    Value<String?> source = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<int?> chapters = const Value.absent(),
    FicStatus? status,
    ReadStatus? readStatus,
    Value<int?> readChapter = const Value.absent(),
    Value<int?> rating = const Value.absent(),
    Value<String?> review = const Value.absent(),
    String? tags,
    Value<DateTime?> createdAt = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    DateTime? addedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    DateTime? modifiedAt,
    bool? isDeleted,
  }) => Fic(
    id: id ?? this.id,
    title: title ?? this.title,
    author: author ?? this.author,
    words: words ?? this.words,
    source: source.present ? source.value : this.source,
    description: description.present ? description.value : this.description,
    chapters: chapters.present ? chapters.value : this.chapters,
    status: status ?? this.status,
    readStatus: readStatus ?? this.readStatus,
    readChapter: readChapter.present ? readChapter.value : this.readChapter,
    rating: rating.present ? rating.value : this.rating,
    review: review.present ? review.value : this.review,
    tags: tags ?? this.tags,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    addedAt: addedAt ?? this.addedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  Fic copyWithCompanion(FicsCompanion data) {
    return Fic(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      words: data.words.present ? data.words.value : this.words,
      source: data.source.present ? data.source.value : this.source,
      description: data.description.present
          ? data.description.value
          : this.description,
      chapters: data.chapters.present ? data.chapters.value : this.chapters,
      status: data.status.present ? data.status.value : this.status,
      readStatus: data.readStatus.present
          ? data.readStatus.value
          : this.readStatus,
      readChapter: data.readChapter.present
          ? data.readChapter.value
          : this.readChapter,
      rating: data.rating.present ? data.rating.value : this.rating,
      review: data.review.present ? data.review.value : this.review,
      tags: data.tags.present ? data.tags.value : this.tags,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      modifiedAt: data.modifiedAt.present
          ? data.modifiedAt.value
          : this.modifiedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Fic(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('words: $words, ')
          ..write('source: $source, ')
          ..write('description: $description, ')
          ..write('chapters: $chapters, ')
          ..write('status: $status, ')
          ..write('readStatus: $readStatus, ')
          ..write('readChapter: $readChapter, ')
          ..write('rating: $rating, ')
          ..write('review: $review, ')
          ..write('tags: $tags, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    author,
    words,
    source,
    description,
    chapters,
    status,
    readStatus,
    readChapter,
    rating,
    review,
    tags,
    createdAt,
    updatedAt,
    addedAt,
    finishedAt,
    modifiedAt,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Fic &&
          other.id == this.id &&
          other.title == this.title &&
          other.author == this.author &&
          other.words == this.words &&
          other.source == this.source &&
          other.description == this.description &&
          other.chapters == this.chapters &&
          other.status == this.status &&
          other.readStatus == this.readStatus &&
          other.readChapter == this.readChapter &&
          other.rating == this.rating &&
          other.review == this.review &&
          other.tags == this.tags &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.addedAt == this.addedAt &&
          other.finishedAt == this.finishedAt &&
          other.modifiedAt == this.modifiedAt &&
          other.isDeleted == this.isDeleted);
}

class FicsCompanion extends UpdateCompanion<Fic> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> author;
  final Value<int> words;
  final Value<String?> source;
  final Value<String?> description;
  final Value<int?> chapters;
  final Value<FicStatus> status;
  final Value<ReadStatus> readStatus;
  final Value<int?> readChapter;
  final Value<int?> rating;
  final Value<String?> review;
  final Value<String> tags;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<DateTime> addedAt;
  final Value<DateTime?> finishedAt;
  final Value<DateTime> modifiedAt;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const FicsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.words = const Value.absent(),
    this.source = const Value.absent(),
    this.description = const Value.absent(),
    this.chapters = const Value.absent(),
    this.status = const Value.absent(),
    this.readStatus = const Value.absent(),
    this.readChapter = const Value.absent(),
    this.rating = const Value.absent(),
    this.review = const Value.absent(),
    this.tags = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FicsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String author,
    required int words,
    this.source = const Value.absent(),
    this.description = const Value.absent(),
    this.chapters = const Value.absent(),
    required FicStatus status,
    required ReadStatus readStatus,
    this.readChapter = const Value.absent(),
    this.rating = const Value.absent(),
    this.review = const Value.absent(),
    this.tags = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : title = Value(title),
       author = Value(author),
       words = Value(words),
       status = Value(status),
       readStatus = Value(readStatus);
  static Insertable<Fic> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? author,
    Expression<int>? words,
    Expression<String>? source,
    Expression<String>? description,
    Expression<int>? chapters,
    Expression<String>? status,
    Expression<String>? readStatus,
    Expression<int>? readChapter,
    Expression<int>? rating,
    Expression<String>? review,
    Expression<String>? tags,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? finishedAt,
    Expression<DateTime>? modifiedAt,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (words != null) 'words': words,
      if (source != null) 'source': source,
      if (description != null) 'description': description,
      if (chapters != null) 'chapters': chapters,
      if (status != null) 'status': status,
      if (readStatus != null) 'read_status': readStatus,
      if (readChapter != null) 'read_chapter': readChapter,
      if (rating != null) 'rating': rating,
      if (review != null) 'review': review,
      if (tags != null) 'tags': tags,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (addedAt != null) 'added_at': addedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (modifiedAt != null) 'modified_at': modifiedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FicsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? author,
    Value<int>? words,
    Value<String?>? source,
    Value<String?>? description,
    Value<int?>? chapters,
    Value<FicStatus>? status,
    Value<ReadStatus>? readStatus,
    Value<int?>? readChapter,
    Value<int?>? rating,
    Value<String?>? review,
    Value<String>? tags,
    Value<DateTime?>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<DateTime>? addedAt,
    Value<DateTime?>? finishedAt,
    Value<DateTime>? modifiedAt,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return FicsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      words: words ?? this.words,
      source: source ?? this.source,
      description: description ?? this.description,
      chapters: chapters ?? this.chapters,
      status: status ?? this.status,
      readStatus: readStatus ?? this.readStatus,
      readChapter: readChapter ?? this.readChapter,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      addedAt: addedAt ?? this.addedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (words.present) {
      map['words'] = Variable<int>(words.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (chapters.present) {
      map['chapters'] = Variable<int>(chapters.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $FicsTable.$converterstatus.toSql(status.value),
      );
    }
    if (readStatus.present) {
      map['read_status'] = Variable<String>(
        $FicsTable.$converterreadStatus.toSql(readStatus.value),
      );
    }
    if (readChapter.present) {
      map['read_chapter'] = Variable<int>(readChapter.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (review.present) {
      map['review'] = Variable<String>(review.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (modifiedAt.present) {
      map['modified_at'] = Variable<DateTime>(modifiedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FicsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('words: $words, ')
          ..write('source: $source, ')
          ..write('description: $description, ')
          ..write('chapters: $chapters, ')
          ..write('status: $status, ')
          ..write('readStatus: $readStatus, ')
          ..write('readChapter: $readChapter, ')
          ..write('rating: $rating, ')
          ..write('review: $review, ')
          ..write('tags: $tags, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$Database extends GeneratedDatabase {
  _$Database(QueryExecutor e) : super(e);
  $DatabaseManager get managers => $DatabaseManager(this);
  late final $FicsTable fics = $FicsTable(this);
  late final FicsDao ficsDao = FicsDao(this as Database);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [fics];
}

typedef $$FicsTableCreateCompanionBuilder =
    FicsCompanion Function({
      Value<String> id,
      required String title,
      required String author,
      required int words,
      Value<String?> source,
      Value<String?> description,
      Value<int?> chapters,
      required FicStatus status,
      required ReadStatus readStatus,
      Value<int?> readChapter,
      Value<int?> rating,
      Value<String?> review,
      Value<String> tags,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<DateTime> addedAt,
      Value<DateTime?> finishedAt,
      Value<DateTime> modifiedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$FicsTableUpdateCompanionBuilder =
    FicsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> author,
      Value<int> words,
      Value<String?> source,
      Value<String?> description,
      Value<int?> chapters,
      Value<FicStatus> status,
      Value<ReadStatus> readStatus,
      Value<int?> readChapter,
      Value<int?> rating,
      Value<String?> review,
      Value<String> tags,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<DateTime> addedAt,
      Value<DateTime?> finishedAt,
      Value<DateTime> modifiedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

class $$FicsTableFilterComposer extends Composer<_$Database, $FicsTable> {
  $$FicsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get words => $composableBuilder(
    column: $table.words,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapters => $composableBuilder(
    column: $table.chapters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FicStatus, FicStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<ReadStatus, ReadStatus, String>
  get readStatus => $composableBuilder(
    column: $table.readStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get readChapter => $composableBuilder(
    column: $table.readChapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get review => $composableBuilder(
    column: $table.review,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FicsTableOrderingComposer extends Composer<_$Database, $FicsTable> {
  $$FicsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get words => $composableBuilder(
    column: $table.words,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapters => $composableBuilder(
    column: $table.chapters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readStatus => $composableBuilder(
    column: $table.readStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readChapter => $composableBuilder(
    column: $table.readChapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get review => $composableBuilder(
    column: $table.review,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FicsTableAnnotationComposer extends Composer<_$Database, $FicsTable> {
  $$FicsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<int> get words =>
      $composableBuilder(column: $table.words, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chapters =>
      $composableBuilder(column: $table.chapters, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FicStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReadStatus, String> get readStatus =>
      $composableBuilder(
        column: $table.readStatus,
        builder: (column) => column,
      );

  GeneratedColumn<int> get readChapter => $composableBuilder(
    column: $table.readChapter,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get review =>
      $composableBuilder(column: $table.review, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);
}

class $$FicsTableTableManager
    extends
        RootTableManager<
          _$Database,
          $FicsTable,
          Fic,
          $$FicsTableFilterComposer,
          $$FicsTableOrderingComposer,
          $$FicsTableAnnotationComposer,
          $$FicsTableCreateCompanionBuilder,
          $$FicsTableUpdateCompanionBuilder,
          (Fic, BaseReferences<_$Database, $FicsTable, Fic>),
          Fic,
          PrefetchHooks Function()
        > {
  $$FicsTableTableManager(_$Database db, $FicsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FicsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FicsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FicsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<int> words = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int?> chapters = const Value.absent(),
                Value<FicStatus> status = const Value.absent(),
                Value<ReadStatus> readStatus = const Value.absent(),
                Value<int?> readChapter = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> review = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<DateTime> modifiedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FicsCompanion(
                id: id,
                title: title,
                author: author,
                words: words,
                source: source,
                description: description,
                chapters: chapters,
                status: status,
                readStatus: readStatus,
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
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String title,
                required String author,
                required int words,
                Value<String?> source = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int?> chapters = const Value.absent(),
                required FicStatus status,
                required ReadStatus readStatus,
                Value<int?> readChapter = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> review = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<DateTime> modifiedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FicsCompanion.insert(
                id: id,
                title: title,
                author: author,
                words: words,
                source: source,
                description: description,
                chapters: chapters,
                status: status,
                readStatus: readStatus,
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
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FicsTableProcessedTableManager =
    ProcessedTableManager<
      _$Database,
      $FicsTable,
      Fic,
      $$FicsTableFilterComposer,
      $$FicsTableOrderingComposer,
      $$FicsTableAnnotationComposer,
      $$FicsTableCreateCompanionBuilder,
      $$FicsTableUpdateCompanionBuilder,
      (Fic, BaseReferences<_$Database, $FicsTable, Fic>),
      Fic,
      PrefetchHooks Function()
    >;

class $DatabaseManager {
  final _$Database _db;
  $DatabaseManager(this._db);
  $$FicsTableTableManager get fics => $$FicsTableTableManager(_db, _db.fics);
}
