// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $WorksTable extends Works with TableInfo<$WorksTable, Work> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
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
  static const VerificationMeta _titleRuMeta = const VerificationMeta('titleRu');
  @override
  late final GeneratedColumn<String> titleRu = GeneratedColumn<String>(
    'title_ru',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleEnMeta = const VerificationMeta('titleEn');
  @override
  late final GeneratedColumn<String> titleEn = GeneratedColumn<String>(
    'title_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleOriginalMeta = const VerificationMeta('titleOriginal');
  @override
  late final GeneratedColumn<String> titleOriginal = GeneratedColumn<String>(
    'title_original',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manga'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta('coverUrl');
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionEnMeta = const VerificationMeta('descriptionEn');
  @override
  late final GeneratedColumn<String> descriptionEn = GeneratedColumn<String>(
    'description_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<double> score = GeneratedColumn<double>(
    'score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chaptersMeta = const VerificationMeta('chapters');
  @override
  late final GeneratedColumn<int> chapters = GeneratedColumn<int>(
    'chapters',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _popularityRankMeta = const VerificationMeta('popularityRank');
  @override
  late final GeneratedColumn<int> popularityRank = GeneratedColumn<int>(
    'popularity_rank',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    titleRu,
    titleEn,
    titleOriginal,
    kind,
    status,
    year,
    author,
    artist,
    coverUrl,
    description,
    descriptionEn,
    score,
    chapters,
    popularityRank,
    source,
    addedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'works';
  @override
  VerificationContext validateIntegrity(Insertable<Work> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_ru')) {
      context.handle(_titleRuMeta, titleRu.isAcceptableOrUnknown(data['title_ru']!, _titleRuMeta));
    }
    if (data.containsKey('title_en')) {
      context.handle(_titleEnMeta, titleEn.isAcceptableOrUnknown(data['title_en']!, _titleEnMeta));
    }
    if (data.containsKey('title_original')) {
      context.handle(
        _titleOriginalMeta,
        titleOriginal.isAcceptableOrUnknown(data['title_original']!, _titleOriginalMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('year')) {
      context.handle(_yearMeta, year.isAcceptableOrUnknown(data['year']!, _yearMeta));
    }
    if (data.containsKey('author')) {
      context.handle(_authorMeta, author.isAcceptableOrUnknown(data['author']!, _authorMeta));
    }
    if (data.containsKey('artist')) {
      context.handle(_artistMeta, artist.isAcceptableOrUnknown(data['artist']!, _artistMeta));
    }
    if (data.containsKey('cover_url')) {
      context.handle(_coverUrlMeta, coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('description_en')) {
      context.handle(
        _descriptionEnMeta,
        descriptionEn.isAcceptableOrUnknown(data['description_en']!, _descriptionEnMeta),
      );
    }
    if (data.containsKey('score')) {
      context.handle(_scoreMeta, score.isAcceptableOrUnknown(data['score']!, _scoreMeta));
    }
    if (data.containsKey('chapters')) {
      context.handle(_chaptersMeta, chapters.isAcceptableOrUnknown(data['chapters']!, _chaptersMeta));
    }
    if (data.containsKey('popularity_rank')) {
      context.handle(
        _popularityRankMeta,
        popularityRank.isAcceptableOrUnknown(data['popularity_rank']!, _popularityRankMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Work map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Work(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      titleRu: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title_ru']),
      titleEn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title_en']),
      titleOriginal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_original'],
      ),
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status']),
      year: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}year']),
      author: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}author']),
      artist: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}artist']),
      coverUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cover_url']),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      descriptionEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description_en'],
      ),
      score: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}score']),
      chapters: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}chapters']),
      popularityRank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}popularity_rank'],
      ),
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $WorksTable createAlias(String alias) {
    return $WorksTable(attachedDatabase, alias);
  }
}

class Work extends DataClass implements Insertable<Work> {
  final int id;
  final String title;
  final String? titleRu;
  final String? titleEn;
  final String? titleOriginal;
  final String kind;
  final String? status;
  final int? year;
  final String? author;
  final String? artist;
  final String? coverUrl;
  final String? description;
  final String? descriptionEn;
  final double? score;
  final int? chapters;

  /// Место в списке популярности Shikimori; null — данных нет.
  final int? popularityRank;
  final String source;
  final DateTime addedAt;
  final DateTime updatedAt;
  const Work({
    required this.id,
    required this.title,
    this.titleRu,
    this.titleEn,
    this.titleOriginal,
    required this.kind,
    this.status,
    this.year,
    this.author,
    this.artist,
    this.coverUrl,
    this.description,
    this.descriptionEn,
    this.score,
    this.chapters,
    this.popularityRank,
    required this.source,
    required this.addedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleRu != null) {
      map['title_ru'] = Variable<String>(titleRu);
    }
    if (!nullToAbsent || titleEn != null) {
      map['title_en'] = Variable<String>(titleEn);
    }
    if (!nullToAbsent || titleOriginal != null) {
      map['title_original'] = Variable<String>(titleOriginal);
    }
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || descriptionEn != null) {
      map['description_en'] = Variable<String>(descriptionEn);
    }
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<double>(score);
    }
    if (!nullToAbsent || chapters != null) {
      map['chapters'] = Variable<int>(chapters);
    }
    if (!nullToAbsent || popularityRank != null) {
      map['popularity_rank'] = Variable<int>(popularityRank);
    }
    map['source'] = Variable<String>(source);
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  WorksCompanion toCompanion(bool nullToAbsent) {
    return WorksCompanion(
      id: Value(id),
      title: Value(title),
      titleRu: titleRu == null && nullToAbsent ? const Value.absent() : Value(titleRu),
      titleEn: titleEn == null && nullToAbsent ? const Value.absent() : Value(titleEn),
      titleOriginal: titleOriginal == null && nullToAbsent ? const Value.absent() : Value(titleOriginal),
      kind: Value(kind),
      status: status == null && nullToAbsent ? const Value.absent() : Value(status),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      author: author == null && nullToAbsent ? const Value.absent() : Value(author),
      artist: artist == null && nullToAbsent ? const Value.absent() : Value(artist),
      coverUrl: coverUrl == null && nullToAbsent ? const Value.absent() : Value(coverUrl),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      descriptionEn: descriptionEn == null && nullToAbsent ? const Value.absent() : Value(descriptionEn),
      score: score == null && nullToAbsent ? const Value.absent() : Value(score),
      chapters: chapters == null && nullToAbsent ? const Value.absent() : Value(chapters),
      popularityRank: popularityRank == null && nullToAbsent ? const Value.absent() : Value(popularityRank),
      source: Value(source),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Work.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Work(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      titleRu: serializer.fromJson<String?>(json['titleRu']),
      titleEn: serializer.fromJson<String?>(json['titleEn']),
      titleOriginal: serializer.fromJson<String?>(json['titleOriginal']),
      kind: serializer.fromJson<String>(json['kind']),
      status: serializer.fromJson<String?>(json['status']),
      year: serializer.fromJson<int?>(json['year']),
      author: serializer.fromJson<String?>(json['author']),
      artist: serializer.fromJson<String?>(json['artist']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      description: serializer.fromJson<String?>(json['description']),
      descriptionEn: serializer.fromJson<String?>(json['descriptionEn']),
      score: serializer.fromJson<double?>(json['score']),
      chapters: serializer.fromJson<int?>(json['chapters']),
      popularityRank: serializer.fromJson<int?>(json['popularityRank']),
      source: serializer.fromJson<String>(json['source']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'titleRu': serializer.toJson<String?>(titleRu),
      'titleEn': serializer.toJson<String?>(titleEn),
      'titleOriginal': serializer.toJson<String?>(titleOriginal),
      'kind': serializer.toJson<String>(kind),
      'status': serializer.toJson<String?>(status),
      'year': serializer.toJson<int?>(year),
      'author': serializer.toJson<String?>(author),
      'artist': serializer.toJson<String?>(artist),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'description': serializer.toJson<String?>(description),
      'descriptionEn': serializer.toJson<String?>(descriptionEn),
      'score': serializer.toJson<double?>(score),
      'chapters': serializer.toJson<int?>(chapters),
      'popularityRank': serializer.toJson<int?>(popularityRank),
      'source': serializer.toJson<String>(source),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Work copyWith({
    int? id,
    String? title,
    Value<String?> titleRu = const Value.absent(),
    Value<String?> titleEn = const Value.absent(),
    Value<String?> titleOriginal = const Value.absent(),
    String? kind,
    Value<String?> status = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> author = const Value.absent(),
    Value<String?> artist = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> descriptionEn = const Value.absent(),
    Value<double?> score = const Value.absent(),
    Value<int?> chapters = const Value.absent(),
    Value<int?> popularityRank = const Value.absent(),
    String? source,
    DateTime? addedAt,
    DateTime? updatedAt,
  }) => Work(
    id: id ?? this.id,
    title: title ?? this.title,
    titleRu: titleRu.present ? titleRu.value : this.titleRu,
    titleEn: titleEn.present ? titleEn.value : this.titleEn,
    titleOriginal: titleOriginal.present ? titleOriginal.value : this.titleOriginal,
    kind: kind ?? this.kind,
    status: status.present ? status.value : this.status,
    year: year.present ? year.value : this.year,
    author: author.present ? author.value : this.author,
    artist: artist.present ? artist.value : this.artist,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    description: description.present ? description.value : this.description,
    descriptionEn: descriptionEn.present ? descriptionEn.value : this.descriptionEn,
    score: score.present ? score.value : this.score,
    chapters: chapters.present ? chapters.value : this.chapters,
    popularityRank: popularityRank.present ? popularityRank.value : this.popularityRank,
    source: source ?? this.source,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Work copyWithCompanion(WorksCompanion data) {
    return Work(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      titleRu: data.titleRu.present ? data.titleRu.value : this.titleRu,
      titleEn: data.titleEn.present ? data.titleEn.value : this.titleEn,
      titleOriginal: data.titleOriginal.present ? data.titleOriginal.value : this.titleOriginal,
      kind: data.kind.present ? data.kind.value : this.kind,
      status: data.status.present ? data.status.value : this.status,
      year: data.year.present ? data.year.value : this.year,
      author: data.author.present ? data.author.value : this.author,
      artist: data.artist.present ? data.artist.value : this.artist,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      description: data.description.present ? data.description.value : this.description,
      descriptionEn: data.descriptionEn.present ? data.descriptionEn.value : this.descriptionEn,
      score: data.score.present ? data.score.value : this.score,
      chapters: data.chapters.present ? data.chapters.value : this.chapters,
      popularityRank: data.popularityRank.present ? data.popularityRank.value : this.popularityRank,
      source: data.source.present ? data.source.value : this.source,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Work(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleRu: $titleRu, ')
          ..write('titleEn: $titleEn, ')
          ..write('titleOriginal: $titleOriginal, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('year: $year, ')
          ..write('author: $author, ')
          ..write('artist: $artist, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('description: $description, ')
          ..write('descriptionEn: $descriptionEn, ')
          ..write('score: $score, ')
          ..write('chapters: $chapters, ')
          ..write('popularityRank: $popularityRank, ')
          ..write('source: $source, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    titleRu,
    titleEn,
    titleOriginal,
    kind,
    status,
    year,
    author,
    artist,
    coverUrl,
    description,
    descriptionEn,
    score,
    chapters,
    popularityRank,
    source,
    addedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Work &&
          other.id == this.id &&
          other.title == this.title &&
          other.titleRu == this.titleRu &&
          other.titleEn == this.titleEn &&
          other.titleOriginal == this.titleOriginal &&
          other.kind == this.kind &&
          other.status == this.status &&
          other.year == this.year &&
          other.author == this.author &&
          other.artist == this.artist &&
          other.coverUrl == this.coverUrl &&
          other.description == this.description &&
          other.descriptionEn == this.descriptionEn &&
          other.score == this.score &&
          other.chapters == this.chapters &&
          other.popularityRank == this.popularityRank &&
          other.source == this.source &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt);
}

class WorksCompanion extends UpdateCompanion<Work> {
  final Value<int> id;
  final Value<String> title;
  final Value<String?> titleRu;
  final Value<String?> titleEn;
  final Value<String?> titleOriginal;
  final Value<String> kind;
  final Value<String?> status;
  final Value<int?> year;
  final Value<String?> author;
  final Value<String?> artist;
  final Value<String?> coverUrl;
  final Value<String?> description;
  final Value<String?> descriptionEn;
  final Value<double?> score;
  final Value<int?> chapters;
  final Value<int?> popularityRank;
  final Value<String> source;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  const WorksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.titleRu = const Value.absent(),
    this.titleEn = const Value.absent(),
    this.titleOriginal = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.year = const Value.absent(),
    this.author = const Value.absent(),
    this.artist = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.description = const Value.absent(),
    this.descriptionEn = const Value.absent(),
    this.score = const Value.absent(),
    this.chapters = const Value.absent(),
    this.popularityRank = const Value.absent(),
    this.source = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  WorksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.titleRu = const Value.absent(),
    this.titleEn = const Value.absent(),
    this.titleOriginal = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.year = const Value.absent(),
    this.author = const Value.absent(),
    this.artist = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.description = const Value.absent(),
    this.descriptionEn = const Value.absent(),
    this.score = const Value.absent(),
    this.chapters = const Value.absent(),
    this.popularityRank = const Value.absent(),
    this.source = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : title = Value(title);
  static Insertable<Work> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? titleRu,
    Expression<String>? titleEn,
    Expression<String>? titleOriginal,
    Expression<String>? kind,
    Expression<String>? status,
    Expression<int>? year,
    Expression<String>? author,
    Expression<String>? artist,
    Expression<String>? coverUrl,
    Expression<String>? description,
    Expression<String>? descriptionEn,
    Expression<double>? score,
    Expression<int>? chapters,
    Expression<int>? popularityRank,
    Expression<String>? source,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (titleRu != null) 'title_ru': titleRu,
      if (titleEn != null) 'title_en': titleEn,
      if (titleOriginal != null) 'title_original': titleOriginal,
      if (kind != null) 'kind': kind,
      if (status != null) 'status': status,
      if (year != null) 'year': year,
      if (author != null) 'author': author,
      if (artist != null) 'artist': artist,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (description != null) 'description': description,
      if (descriptionEn != null) 'description_en': descriptionEn,
      if (score != null) 'score': score,
      if (chapters != null) 'chapters': chapters,
      if (popularityRank != null) 'popularity_rank': popularityRank,
      if (source != null) 'source': source,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  WorksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String?>? titleRu,
    Value<String?>? titleEn,
    Value<String?>? titleOriginal,
    Value<String>? kind,
    Value<String?>? status,
    Value<int?>? year,
    Value<String?>? author,
    Value<String?>? artist,
    Value<String?>? coverUrl,
    Value<String?>? description,
    Value<String?>? descriptionEn,
    Value<double?>? score,
    Value<int?>? chapters,
    Value<int?>? popularityRank,
    Value<String>? source,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
  }) {
    return WorksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      titleRu: titleRu ?? this.titleRu,
      titleEn: titleEn ?? this.titleEn,
      titleOriginal: titleOriginal ?? this.titleOriginal,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      year: year ?? this.year,
      author: author ?? this.author,
      artist: artist ?? this.artist,
      coverUrl: coverUrl ?? this.coverUrl,
      description: description ?? this.description,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      score: score ?? this.score,
      chapters: chapters ?? this.chapters,
      popularityRank: popularityRank ?? this.popularityRank,
      source: source ?? this.source,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleRu.present) {
      map['title_ru'] = Variable<String>(titleRu.value);
    }
    if (titleEn.present) {
      map['title_en'] = Variable<String>(titleEn.value);
    }
    if (titleOriginal.present) {
      map['title_original'] = Variable<String>(titleOriginal.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (descriptionEn.present) {
      map['description_en'] = Variable<String>(descriptionEn.value);
    }
    if (score.present) {
      map['score'] = Variable<double>(score.value);
    }
    if (chapters.present) {
      map['chapters'] = Variable<int>(chapters.value);
    }
    if (popularityRank.present) {
      map['popularity_rank'] = Variable<int>(popularityRank.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleRu: $titleRu, ')
          ..write('titleEn: $titleEn, ')
          ..write('titleOriginal: $titleOriginal, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('year: $year, ')
          ..write('author: $author, ')
          ..write('artist: $artist, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('description: $description, ')
          ..write('descriptionEn: $descriptionEn, ')
          ..write('score: $score, ')
          ..write('chapters: $chapters, ')
          ..write('popularityRank: $popularityRank, ')
          ..write('source: $source, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $WorkTitlesTable extends WorkTitles with TableInfo<$WorkTitlesTable, WorkTitle> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkTitlesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normMeta = const VerificationMeta('norm');
  @override
  late final GeneratedColumn<String> norm = GeneratedColumn<String>(
    'norm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _byUserMeta = const VerificationMeta('byUser');
  @override
  late final GeneratedColumn<bool> byUser = GeneratedColumn<bool>(
    'by_user',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("by_user" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, workId, value, norm, lang, byUser];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_titles';
  @override
  VerificationContext validateIntegrity(Insertable<WorkTitle> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('norm')) {
      context.handle(_normMeta, norm.isAcceptableOrUnknown(data['norm']!, _normMeta));
    } else if (isInserting) {
      context.missing(_normMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(_langMeta, lang.isAcceptableOrUnknown(data['lang']!, _langMeta));
    }
    if (data.containsKey('by_user')) {
      context.handle(_byUserMeta, byUser.isAcceptableOrUnknown(data['by_user']!, _byUserMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workId, norm},
  ];
  @override
  WorkTitle map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkTitle(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      norm: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}norm'])!,
      lang: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}lang']),
      byUser: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}by_user'])!,
    );
  }

  @override
  $WorkTitlesTable createAlias(String alias) {
    return $WorkTitlesTable(attachedDatabase, alias);
  }
}

class WorkTitle extends DataClass implements Insertable<WorkTitle> {
  final int id;
  final int workId;
  final String value;
  final String norm;
  final String? lang;

  /// Название добавлено пользователем и не удаляется при обновлении метаданных.
  final bool byUser;
  const WorkTitle({
    required this.id,
    required this.workId,
    required this.value,
    required this.norm,
    this.lang,
    required this.byUser,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['work_id'] = Variable<int>(workId);
    map['value'] = Variable<String>(value);
    map['norm'] = Variable<String>(norm);
    if (!nullToAbsent || lang != null) {
      map['lang'] = Variable<String>(lang);
    }
    map['by_user'] = Variable<bool>(byUser);
    return map;
  }

  WorkTitlesCompanion toCompanion(bool nullToAbsent) {
    return WorkTitlesCompanion(
      id: Value(id),
      workId: Value(workId),
      value: Value(value),
      norm: Value(norm),
      lang: lang == null && nullToAbsent ? const Value.absent() : Value(lang),
      byUser: Value(byUser),
    );
  }

  factory WorkTitle.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkTitle(
      id: serializer.fromJson<int>(json['id']),
      workId: serializer.fromJson<int>(json['workId']),
      value: serializer.fromJson<String>(json['value']),
      norm: serializer.fromJson<String>(json['norm']),
      lang: serializer.fromJson<String?>(json['lang']),
      byUser: serializer.fromJson<bool>(json['byUser']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'workId': serializer.toJson<int>(workId),
      'value': serializer.toJson<String>(value),
      'norm': serializer.toJson<String>(norm),
      'lang': serializer.toJson<String?>(lang),
      'byUser': serializer.toJson<bool>(byUser),
    };
  }

  WorkTitle copyWith({
    int? id,
    int? workId,
    String? value,
    String? norm,
    Value<String?> lang = const Value.absent(),
    bool? byUser,
  }) => WorkTitle(
    id: id ?? this.id,
    workId: workId ?? this.workId,
    value: value ?? this.value,
    norm: norm ?? this.norm,
    lang: lang.present ? lang.value : this.lang,
    byUser: byUser ?? this.byUser,
  );
  WorkTitle copyWithCompanion(WorkTitlesCompanion data) {
    return WorkTitle(
      id: data.id.present ? data.id.value : this.id,
      workId: data.workId.present ? data.workId.value : this.workId,
      value: data.value.present ? data.value.value : this.value,
      norm: data.norm.present ? data.norm.value : this.norm,
      lang: data.lang.present ? data.lang.value : this.lang,
      byUser: data.byUser.present ? data.byUser.value : this.byUser,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkTitle(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('value: $value, ')
          ..write('norm: $norm, ')
          ..write('lang: $lang, ')
          ..write('byUser: $byUser')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, workId, value, norm, lang, byUser);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkTitle &&
          other.id == this.id &&
          other.workId == this.workId &&
          other.value == this.value &&
          other.norm == this.norm &&
          other.lang == this.lang &&
          other.byUser == this.byUser);
}

class WorkTitlesCompanion extends UpdateCompanion<WorkTitle> {
  final Value<int> id;
  final Value<int> workId;
  final Value<String> value;
  final Value<String> norm;
  final Value<String?> lang;
  final Value<bool> byUser;
  const WorkTitlesCompanion({
    this.id = const Value.absent(),
    this.workId = const Value.absent(),
    this.value = const Value.absent(),
    this.norm = const Value.absent(),
    this.lang = const Value.absent(),
    this.byUser = const Value.absent(),
  });
  WorkTitlesCompanion.insert({
    this.id = const Value.absent(),
    required int workId,
    required String value,
    required String norm,
    this.lang = const Value.absent(),
    this.byUser = const Value.absent(),
  }) : workId = Value(workId),
       value = Value(value),
       norm = Value(norm);
  static Insertable<WorkTitle> custom({
    Expression<int>? id,
    Expression<int>? workId,
    Expression<String>? value,
    Expression<String>? norm,
    Expression<String>? lang,
    Expression<bool>? byUser,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workId != null) 'work_id': workId,
      if (value != null) 'value': value,
      if (norm != null) 'norm': norm,
      if (lang != null) 'lang': lang,
      if (byUser != null) 'by_user': byUser,
    });
  }

  WorkTitlesCompanion copyWith({
    Value<int>? id,
    Value<int>? workId,
    Value<String>? value,
    Value<String>? norm,
    Value<String?>? lang,
    Value<bool>? byUser,
  }) {
    return WorkTitlesCompanion(
      id: id ?? this.id,
      workId: workId ?? this.workId,
      value: value ?? this.value,
      norm: norm ?? this.norm,
      lang: lang ?? this.lang,
      byUser: byUser ?? this.byUser,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (norm.present) {
      map['norm'] = Variable<String>(norm.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (byUser.present) {
      map['by_user'] = Variable<bool>(byUser.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkTitlesCompanion(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('value: $value, ')
          ..write('norm: $norm, ')
          ..write('lang: $lang, ')
          ..write('byUser: $byUser')
          ..write(')'))
        .toString();
  }
}

class $WorkExternalIdsTable extends WorkExternalIds with TableInfo<$WorkExternalIdsTable, WorkExternalId> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkExternalIdsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta('externalId');
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  @override
  List<GeneratedColumn> get $columns => [source, externalId, workId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_external_ids';
  @override
  VerificationContext validateIntegrity(Insertable<WorkExternalId> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_externalIdMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {source, externalId};
  @override
  WorkExternalId map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkExternalId(
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      )!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
    );
  }

  @override
  $WorkExternalIdsTable createAlias(String alias) {
    return $WorkExternalIdsTable(attachedDatabase, alias);
  }
}

class WorkExternalId extends DataClass implements Insertable<WorkExternalId> {
  final String source;
  final String externalId;
  final int workId;
  const WorkExternalId({required this.source, required this.externalId, required this.workId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source'] = Variable<String>(source);
    map['external_id'] = Variable<String>(externalId);
    map['work_id'] = Variable<int>(workId);
    return map;
  }

  WorkExternalIdsCompanion toCompanion(bool nullToAbsent) {
    return WorkExternalIdsCompanion(
      source: Value(source),
      externalId: Value(externalId),
      workId: Value(workId),
    );
  }

  factory WorkExternalId.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkExternalId(
      source: serializer.fromJson<String>(json['source']),
      externalId: serializer.fromJson<String>(json['externalId']),
      workId: serializer.fromJson<int>(json['workId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'source': serializer.toJson<String>(source),
      'externalId': serializer.toJson<String>(externalId),
      'workId': serializer.toJson<int>(workId),
    };
  }

  WorkExternalId copyWith({String? source, String? externalId, int? workId}) => WorkExternalId(
    source: source ?? this.source,
    externalId: externalId ?? this.externalId,
    workId: workId ?? this.workId,
  );
  WorkExternalId copyWithCompanion(WorkExternalIdsCompanion data) {
    return WorkExternalId(
      source: data.source.present ? data.source.value : this.source,
      externalId: data.externalId.present ? data.externalId.value : this.externalId,
      workId: data.workId.present ? data.workId.value : this.workId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkExternalId(')
          ..write('source: $source, ')
          ..write('externalId: $externalId, ')
          ..write('workId: $workId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(source, externalId, workId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkExternalId &&
          other.source == this.source &&
          other.externalId == this.externalId &&
          other.workId == this.workId);
}

class WorkExternalIdsCompanion extends UpdateCompanion<WorkExternalId> {
  final Value<String> source;
  final Value<String> externalId;
  final Value<int> workId;
  final Value<int> rowid;
  const WorkExternalIdsCompanion({
    this.source = const Value.absent(),
    this.externalId = const Value.absent(),
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkExternalIdsCompanion.insert({
    required String source,
    required String externalId,
    required int workId,
    this.rowid = const Value.absent(),
  }) : source = Value(source),
       externalId = Value(externalId),
       workId = Value(workId);
  static Insertable<WorkExternalId> custom({
    Expression<String>? source,
    Expression<String>? externalId,
    Expression<int>? workId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (source != null) 'source': source,
      if (externalId != null) 'external_id': externalId,
      if (workId != null) 'work_id': workId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkExternalIdsCompanion copyWith({
    Value<String>? source,
    Value<String>? externalId,
    Value<int>? workId,
    Value<int>? rowid,
  }) {
    return WorkExternalIdsCompanion(
      source: source ?? this.source,
      externalId: externalId ?? this.externalId,
      workId: workId ?? this.workId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkExternalIdsCompanion(')
          ..write('source: $source, ')
          ..write('externalId: $externalId, ')
          ..write('workId: $workId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GenresTable extends Genres with TableInfo<$GenresTable, Genre> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('genre'),
  );
  static const VerificationMeta _shikimoriIdMeta = const VerificationMeta('shikimoriId');
  @override
  late final GeneratedColumn<String> shikimoriId = GeneratedColumn<String>(
    'shikimori_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, kind, shikimoriId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genres';
  @override
  VerificationContext validateIntegrity(Insertable<Genre> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('shikimori_id')) {
      context.handle(
        _shikimoriIdMeta,
        shikimoriId.isAcceptableOrUnknown(data['shikimori_id']!, _shikimoriIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Genre map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Genre(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      shikimoriId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shikimori_id'],
      ),
    );
  }

  @override
  $GenresTable createAlias(String alias) {
    return $GenresTable(attachedDatabase, alias);
  }
}

class Genre extends DataClass implements Insertable<Genre> {
  final int id;
  final String name;
  final String kind;

  /// Идентификатор жанра в Shikimori для серверного фильтра.
  final String? shikimoriId;
  const Genre({required this.id, required this.name, required this.kind, this.shikimoriId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || shikimoriId != null) {
      map['shikimori_id'] = Variable<String>(shikimoriId);
    }
    return map;
  }

  GenresCompanion toCompanion(bool nullToAbsent) {
    return GenresCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      shikimoriId: shikimoriId == null && nullToAbsent ? const Value.absent() : Value(shikimoriId),
    );
  }

  factory Genre.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Genre(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      shikimoriId: serializer.fromJson<String?>(json['shikimoriId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'shikimoriId': serializer.toJson<String?>(shikimoriId),
    };
  }

  Genre copyWith({int? id, String? name, String? kind, Value<String?> shikimoriId = const Value.absent()}) =>
      Genre(
        id: id ?? this.id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        shikimoriId: shikimoriId.present ? shikimoriId.value : this.shikimoriId,
      );
  Genre copyWithCompanion(GenresCompanion data) {
    return Genre(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      shikimoriId: data.shikimoriId.present ? data.shikimoriId.value : this.shikimoriId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Genre(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('shikimoriId: $shikimoriId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, kind, shikimoriId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Genre &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.shikimoriId == this.shikimoriId);
}

class GenresCompanion extends UpdateCompanion<Genre> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<String?> shikimoriId;
  const GenresCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.shikimoriId = const Value.absent(),
  });
  GenresCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.kind = const Value.absent(),
    this.shikimoriId = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Genre> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? shikimoriId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (shikimoriId != null) 'shikimori_id': shikimoriId,
    });
  }

  GenresCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<String?>? shikimoriId,
  }) {
    return GenresCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      shikimoriId: shikimoriId ?? this.shikimoriId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (shikimoriId.present) {
      map['shikimori_id'] = Variable<String>(shikimoriId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenresCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('shikimoriId: $shikimoriId')
          ..write(')'))
        .toString();
  }
}

class $WorkGenresTable extends WorkGenres with TableInfo<$WorkGenresTable, WorkGenre> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkGenresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta('genreId');
  @override
  late final GeneratedColumn<int> genreId = GeneratedColumn<int>(
    'genre_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES genres (id) ON DELETE CASCADE'),
  );
  @override
  List<GeneratedColumn> get $columns => [workId, genreId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_genres';
  @override
  VerificationContext validateIntegrity(Insertable<WorkGenre> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('genre_id')) {
      context.handle(_genreIdMeta, genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta));
    } else if (isInserting) {
      context.missing(_genreIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {workId, genreId};
  @override
  WorkGenre map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkGenre(
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      genreId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}genre_id'])!,
    );
  }

  @override
  $WorkGenresTable createAlias(String alias) {
    return $WorkGenresTable(attachedDatabase, alias);
  }
}

class WorkGenre extends DataClass implements Insertable<WorkGenre> {
  final int workId;
  final int genreId;
  const WorkGenre({required this.workId, required this.genreId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['work_id'] = Variable<int>(workId);
    map['genre_id'] = Variable<int>(genreId);
    return map;
  }

  WorkGenresCompanion toCompanion(bool nullToAbsent) {
    return WorkGenresCompanion(workId: Value(workId), genreId: Value(genreId));
  }

  factory WorkGenre.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkGenre(
      workId: serializer.fromJson<int>(json['workId']),
      genreId: serializer.fromJson<int>(json['genreId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'workId': serializer.toJson<int>(workId),
      'genreId': serializer.toJson<int>(genreId),
    };
  }

  WorkGenre copyWith({int? workId, int? genreId}) =>
      WorkGenre(workId: workId ?? this.workId, genreId: genreId ?? this.genreId);
  WorkGenre copyWithCompanion(WorkGenresCompanion data) {
    return WorkGenre(
      workId: data.workId.present ? data.workId.value : this.workId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkGenre(')
          ..write('workId: $workId, ')
          ..write('genreId: $genreId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(workId, genreId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkGenre && other.workId == this.workId && other.genreId == this.genreId);
}

class WorkGenresCompanion extends UpdateCompanion<WorkGenre> {
  final Value<int> workId;
  final Value<int> genreId;
  final Value<int> rowid;
  const WorkGenresCompanion({
    this.workId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkGenresCompanion.insert({required int workId, required int genreId, this.rowid = const Value.absent()})
    : workId = Value(workId),
      genreId = Value(genreId);
  static Insertable<WorkGenre> custom({
    Expression<int>? workId,
    Expression<int>? genreId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (workId != null) 'work_id': workId,
      if (genreId != null) 'genre_id': genreId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkGenresCompanion copyWith({Value<int>? workId, Value<int>? genreId, Value<int>? rowid}) {
    return WorkGenresCompanion(
      workId: workId ?? this.workId,
      genreId: genreId ?? this.genreId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<int>(genreId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkGenresCompanion(')
          ..write('workId: $workId, ')
          ..write('genreId: $genreId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WorkAnimeTable extends WorkAnime with TableInfo<$WorkAnimeTable, WorkAnimeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkAnimeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _animeIdMeta = const VerificationMeta('animeId');
  @override
  late final GeneratedColumn<String> animeId = GeneratedColumn<String>(
    'anime_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _titleEnMeta = const VerificationMeta('titleEn');
  @override
  late final GeneratedColumn<String> titleEn = GeneratedColumn<String>(
    'title_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _episodesMeta = const VerificationMeta('episodes');
  @override
  late final GeneratedColumn<int> episodes = GeneratedColumn<int>(
    'episodes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _episodesAiredMeta = const VerificationMeta('episodesAired');
  @override
  late final GeneratedColumn<int> episodesAired = GeneratedColumn<int>(
    'episodes_aired',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextEpisodeAtMeta = const VerificationMeta('nextEpisodeAt');
  @override
  late final GeneratedColumn<DateTime> nextEpisodeAt = GeneratedColumn<DateTime>(
    'next_episode_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta('coverUrl');
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    workId,
    animeId,
    title,
    titleEn,
    kind,
    status,
    episodes,
    episodesAired,
    nextEpisodeAt,
    year,
    coverUrl,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'work_anime';
  @override
  VerificationContext validateIntegrity(Insertable<WorkAnimeData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('anime_id')) {
      context.handle(_animeIdMeta, animeId.isAcceptableOrUnknown(data['anime_id']!, _animeIdMeta));
    } else if (isInserting) {
      context.missing(_animeIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_en')) {
      context.handle(_titleEnMeta, titleEn.isAcceptableOrUnknown(data['title_en']!, _titleEnMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('episodes')) {
      context.handle(_episodesMeta, episodes.isAcceptableOrUnknown(data['episodes']!, _episodesMeta));
    }
    if (data.containsKey('episodes_aired')) {
      context.handle(
        _episodesAiredMeta,
        episodesAired.isAcceptableOrUnknown(data['episodes_aired']!, _episodesAiredMeta),
      );
    }
    if (data.containsKey('next_episode_at')) {
      context.handle(
        _nextEpisodeAtMeta,
        nextEpisodeAt.isAcceptableOrUnknown(data['next_episode_at']!, _nextEpisodeAtMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(_yearMeta, year.isAcceptableOrUnknown(data['year']!, _yearMeta));
    }
    if (data.containsKey('cover_url')) {
      context.handle(_coverUrlMeta, coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {workId, animeId};
  @override
  WorkAnimeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkAnimeData(
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      animeId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}anime_id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      titleEn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title_en']),
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind']),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status']),
      episodes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}episodes']),
      episodesAired: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}episodes_aired'],
      ),
      nextEpisodeAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_episode_at'],
      ),
      year: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}year']),
      coverUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cover_url']),
    );
  }

  @override
  $WorkAnimeTable createAlias(String alias) {
    return $WorkAnimeTable(attachedDatabase, alias);
  }
}

class WorkAnimeData extends DataClass implements Insertable<WorkAnimeData> {
  final int workId;
  final String animeId;
  final String title;
  final String? titleEn;
  final String? kind;
  final String? status;
  final int? episodes;
  final int? episodesAired;
  final DateTime? nextEpisodeAt;
  final int? year;
  final String? coverUrl;
  const WorkAnimeData({
    required this.workId,
    required this.animeId,
    required this.title,
    this.titleEn,
    this.kind,
    this.status,
    this.episodes,
    this.episodesAired,
    this.nextEpisodeAt,
    this.year,
    this.coverUrl,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['work_id'] = Variable<int>(workId);
    map['anime_id'] = Variable<String>(animeId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleEn != null) {
      map['title_en'] = Variable<String>(titleEn);
    }
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(kind);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || episodes != null) {
      map['episodes'] = Variable<int>(episodes);
    }
    if (!nullToAbsent || episodesAired != null) {
      map['episodes_aired'] = Variable<int>(episodesAired);
    }
    if (!nullToAbsent || nextEpisodeAt != null) {
      map['next_episode_at'] = Variable<DateTime>(nextEpisodeAt);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    return map;
  }

  WorkAnimeCompanion toCompanion(bool nullToAbsent) {
    return WorkAnimeCompanion(
      workId: Value(workId),
      animeId: Value(animeId),
      title: Value(title),
      titleEn: titleEn == null && nullToAbsent ? const Value.absent() : Value(titleEn),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      status: status == null && nullToAbsent ? const Value.absent() : Value(status),
      episodes: episodes == null && nullToAbsent ? const Value.absent() : Value(episodes),
      episodesAired: episodesAired == null && nullToAbsent ? const Value.absent() : Value(episodesAired),
      nextEpisodeAt: nextEpisodeAt == null && nullToAbsent ? const Value.absent() : Value(nextEpisodeAt),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      coverUrl: coverUrl == null && nullToAbsent ? const Value.absent() : Value(coverUrl),
    );
  }

  factory WorkAnimeData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkAnimeData(
      workId: serializer.fromJson<int>(json['workId']),
      animeId: serializer.fromJson<String>(json['animeId']),
      title: serializer.fromJson<String>(json['title']),
      titleEn: serializer.fromJson<String?>(json['titleEn']),
      kind: serializer.fromJson<String?>(json['kind']),
      status: serializer.fromJson<String?>(json['status']),
      episodes: serializer.fromJson<int?>(json['episodes']),
      episodesAired: serializer.fromJson<int?>(json['episodesAired']),
      nextEpisodeAt: serializer.fromJson<DateTime?>(json['nextEpisodeAt']),
      year: serializer.fromJson<int?>(json['year']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'workId': serializer.toJson<int>(workId),
      'animeId': serializer.toJson<String>(animeId),
      'title': serializer.toJson<String>(title),
      'titleEn': serializer.toJson<String?>(titleEn),
      'kind': serializer.toJson<String?>(kind),
      'status': serializer.toJson<String?>(status),
      'episodes': serializer.toJson<int?>(episodes),
      'episodesAired': serializer.toJson<int?>(episodesAired),
      'nextEpisodeAt': serializer.toJson<DateTime?>(nextEpisodeAt),
      'year': serializer.toJson<int?>(year),
      'coverUrl': serializer.toJson<String?>(coverUrl),
    };
  }

  WorkAnimeData copyWith({
    int? workId,
    String? animeId,
    String? title,
    Value<String?> titleEn = const Value.absent(),
    Value<String?> kind = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<int?> episodes = const Value.absent(),
    Value<int?> episodesAired = const Value.absent(),
    Value<DateTime?> nextEpisodeAt = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
  }) => WorkAnimeData(
    workId: workId ?? this.workId,
    animeId: animeId ?? this.animeId,
    title: title ?? this.title,
    titleEn: titleEn.present ? titleEn.value : this.titleEn,
    kind: kind.present ? kind.value : this.kind,
    status: status.present ? status.value : this.status,
    episodes: episodes.present ? episodes.value : this.episodes,
    episodesAired: episodesAired.present ? episodesAired.value : this.episodesAired,
    nextEpisodeAt: nextEpisodeAt.present ? nextEpisodeAt.value : this.nextEpisodeAt,
    year: year.present ? year.value : this.year,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
  );
  WorkAnimeData copyWithCompanion(WorkAnimeCompanion data) {
    return WorkAnimeData(
      workId: data.workId.present ? data.workId.value : this.workId,
      animeId: data.animeId.present ? data.animeId.value : this.animeId,
      title: data.title.present ? data.title.value : this.title,
      titleEn: data.titleEn.present ? data.titleEn.value : this.titleEn,
      kind: data.kind.present ? data.kind.value : this.kind,
      status: data.status.present ? data.status.value : this.status,
      episodes: data.episodes.present ? data.episodes.value : this.episodes,
      episodesAired: data.episodesAired.present ? data.episodesAired.value : this.episodesAired,
      nextEpisodeAt: data.nextEpisodeAt.present ? data.nextEpisodeAt.value : this.nextEpisodeAt,
      year: data.year.present ? data.year.value : this.year,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkAnimeData(')
          ..write('workId: $workId, ')
          ..write('animeId: $animeId, ')
          ..write('title: $title, ')
          ..write('titleEn: $titleEn, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('episodes: $episodes, ')
          ..write('episodesAired: $episodesAired, ')
          ..write('nextEpisodeAt: $nextEpisodeAt, ')
          ..write('year: $year, ')
          ..write('coverUrl: $coverUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    workId,
    animeId,
    title,
    titleEn,
    kind,
    status,
    episodes,
    episodesAired,
    nextEpisodeAt,
    year,
    coverUrl,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkAnimeData &&
          other.workId == this.workId &&
          other.animeId == this.animeId &&
          other.title == this.title &&
          other.titleEn == this.titleEn &&
          other.kind == this.kind &&
          other.status == this.status &&
          other.episodes == this.episodes &&
          other.episodesAired == this.episodesAired &&
          other.nextEpisodeAt == this.nextEpisodeAt &&
          other.year == this.year &&
          other.coverUrl == this.coverUrl);
}

class WorkAnimeCompanion extends UpdateCompanion<WorkAnimeData> {
  final Value<int> workId;
  final Value<String> animeId;
  final Value<String> title;
  final Value<String?> titleEn;
  final Value<String?> kind;
  final Value<String?> status;
  final Value<int?> episodes;
  final Value<int?> episodesAired;
  final Value<DateTime?> nextEpisodeAt;
  final Value<int?> year;
  final Value<String?> coverUrl;
  final Value<int> rowid;
  const WorkAnimeCompanion({
    this.workId = const Value.absent(),
    this.animeId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleEn = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.episodes = const Value.absent(),
    this.episodesAired = const Value.absent(),
    this.nextEpisodeAt = const Value.absent(),
    this.year = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkAnimeCompanion.insert({
    required int workId,
    required String animeId,
    required String title,
    this.titleEn = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.episodes = const Value.absent(),
    this.episodesAired = const Value.absent(),
    this.nextEpisodeAt = const Value.absent(),
    this.year = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : workId = Value(workId),
       animeId = Value(animeId),
       title = Value(title);
  static Insertable<WorkAnimeData> custom({
    Expression<int>? workId,
    Expression<String>? animeId,
    Expression<String>? title,
    Expression<String>? titleEn,
    Expression<String>? kind,
    Expression<String>? status,
    Expression<int>? episodes,
    Expression<int>? episodesAired,
    Expression<DateTime>? nextEpisodeAt,
    Expression<int>? year,
    Expression<String>? coverUrl,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (workId != null) 'work_id': workId,
      if (animeId != null) 'anime_id': animeId,
      if (title != null) 'title': title,
      if (titleEn != null) 'title_en': titleEn,
      if (kind != null) 'kind': kind,
      if (status != null) 'status': status,
      if (episodes != null) 'episodes': episodes,
      if (episodesAired != null) 'episodes_aired': episodesAired,
      if (nextEpisodeAt != null) 'next_episode_at': nextEpisodeAt,
      if (year != null) 'year': year,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkAnimeCompanion copyWith({
    Value<int>? workId,
    Value<String>? animeId,
    Value<String>? title,
    Value<String?>? titleEn,
    Value<String?>? kind,
    Value<String?>? status,
    Value<int?>? episodes,
    Value<int?>? episodesAired,
    Value<DateTime?>? nextEpisodeAt,
    Value<int?>? year,
    Value<String?>? coverUrl,
    Value<int>? rowid,
  }) {
    return WorkAnimeCompanion(
      workId: workId ?? this.workId,
      animeId: animeId ?? this.animeId,
      title: title ?? this.title,
      titleEn: titleEn ?? this.titleEn,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      episodes: episodes ?? this.episodes,
      episodesAired: episodesAired ?? this.episodesAired,
      nextEpisodeAt: nextEpisodeAt ?? this.nextEpisodeAt,
      year: year ?? this.year,
      coverUrl: coverUrl ?? this.coverUrl,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (animeId.present) {
      map['anime_id'] = Variable<String>(animeId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleEn.present) {
      map['title_en'] = Variable<String>(titleEn.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (episodes.present) {
      map['episodes'] = Variable<int>(episodes.value);
    }
    if (episodesAired.present) {
      map['episodes_aired'] = Variable<int>(episodesAired.value);
    }
    if (nextEpisodeAt.present) {
      map['next_episode_at'] = Variable<DateTime>(nextEpisodeAt.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkAnimeCompanion(')
          ..write('workId: $workId, ')
          ..write('animeId: $animeId, ')
          ..write('title: $title, ')
          ..write('titleEn: $titleEn, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('episodes: $episodes, ')
          ..write('episodesAired: $episodesAired, ')
          ..write('nextEpisodeAt: $nextEpisodeAt, ')
          ..write('year: $year, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnimeVideosTable extends AnimeVideos with TableInfo<$AnimeVideosTable, AnimeVideo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnimeVideosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _animeIdMeta = const VerificationMeta('animeId');
  @override
  late final GeneratedColumn<String> animeId = GeneratedColumn<String>(
    'anime_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _videoIdMeta = const VerificationMeta('videoId');
  @override
  late final GeneratedColumn<String> videoId = GeneratedColumn<String>(
    'video_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [animeId, videoId, title, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'anime_videos';
  @override
  VerificationContext validateIntegrity(Insertable<AnimeVideo> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('anime_id')) {
      context.handle(_animeIdMeta, animeId.isAcceptableOrUnknown(data['anime_id']!, _animeIdMeta));
    } else if (isInserting) {
      context.missing(_animeIdMeta);
    }
    if (data.containsKey('video_id')) {
      context.handle(_videoIdMeta, videoId.isAcceptableOrUnknown(data['video_id']!, _videoIdMeta));
    } else if (isInserting) {
      context.missing(_videoIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {animeId, videoId};
  @override
  AnimeVideo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnimeVideo(
      animeId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}anime_id'])!,
      videoId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}video_id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $AnimeVideosTable createAlias(String alias) {
    return $AnimeVideosTable(attachedDatabase, alias);
  }
}

class AnimeVideo extends DataClass implements Insertable<AnimeVideo> {
  final String animeId;
  final String videoId;
  final String title;
  final DateTime addedAt;
  const AnimeVideo({
    required this.animeId,
    required this.videoId,
    required this.title,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['anime_id'] = Variable<String>(animeId);
    map['video_id'] = Variable<String>(videoId);
    map['title'] = Variable<String>(title);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  AnimeVideosCompanion toCompanion(bool nullToAbsent) {
    return AnimeVideosCompanion(
      animeId: Value(animeId),
      videoId: Value(videoId),
      title: Value(title),
      addedAt: Value(addedAt),
    );
  }

  factory AnimeVideo.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnimeVideo(
      animeId: serializer.fromJson<String>(json['animeId']),
      videoId: serializer.fromJson<String>(json['videoId']),
      title: serializer.fromJson<String>(json['title']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'animeId': serializer.toJson<String>(animeId),
      'videoId': serializer.toJson<String>(videoId),
      'title': serializer.toJson<String>(title),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  AnimeVideo copyWith({String? animeId, String? videoId, String? title, DateTime? addedAt}) => AnimeVideo(
    animeId: animeId ?? this.animeId,
    videoId: videoId ?? this.videoId,
    title: title ?? this.title,
    addedAt: addedAt ?? this.addedAt,
  );
  AnimeVideo copyWithCompanion(AnimeVideosCompanion data) {
    return AnimeVideo(
      animeId: data.animeId.present ? data.animeId.value : this.animeId,
      videoId: data.videoId.present ? data.videoId.value : this.videoId,
      title: data.title.present ? data.title.value : this.title,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnimeVideo(')
          ..write('animeId: $animeId, ')
          ..write('videoId: $videoId, ')
          ..write('title: $title, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(animeId, videoId, title, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnimeVideo &&
          other.animeId == this.animeId &&
          other.videoId == this.videoId &&
          other.title == this.title &&
          other.addedAt == this.addedAt);
}

class AnimeVideosCompanion extends UpdateCompanion<AnimeVideo> {
  final Value<String> animeId;
  final Value<String> videoId;
  final Value<String> title;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const AnimeVideosCompanion({
    this.animeId = const Value.absent(),
    this.videoId = const Value.absent(),
    this.title = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnimeVideosCompanion.insert({
    required String animeId,
    required String videoId,
    required String title,
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : animeId = Value(animeId),
       videoId = Value(videoId),
       title = Value(title);
  static Insertable<AnimeVideo> custom({
    Expression<String>? animeId,
    Expression<String>? videoId,
    Expression<String>? title,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (animeId != null) 'anime_id': animeId,
      if (videoId != null) 'video_id': videoId,
      if (title != null) 'title': title,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnimeVideosCompanion copyWith({
    Value<String>? animeId,
    Value<String>? videoId,
    Value<String>? title,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return AnimeVideosCompanion(
      animeId: animeId ?? this.animeId,
      videoId: videoId ?? this.videoId,
      title: title ?? this.title,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (animeId.present) {
      map['anime_id'] = Variable<String>(animeId.value);
    }
    if (videoId.present) {
      map['video_id'] = Variable<String>(videoId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnimeVideosCompanion(')
          ..write('animeId: $animeId, ')
          ..write('videoId: $videoId, ')
          ..write('title: $title, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WebPlacesTable extends WebPlaces with TableInfo<$WebPlacesTable, WebPlace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WebPlacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _queryMeta = const VerificationMeta('query');
  @override
  late final GeneratedColumn<String> query = GeneratedColumn<String>(
    'query',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta('imageUrl');
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _animeIdMeta = const VerificationMeta('animeId');
  @override
  late final GeneratedColumn<String> animeId = GeneratedColumn<String>(
    'anime_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [key, url, title, query, source, imageUrl, animeId, workId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'web_places';
  @override
  VerificationContext validateIntegrity(Insertable<WebPlace> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('url')) {
      context.handle(_urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('query')) {
      context.handle(_queryMeta, query.isAcceptableOrUnknown(data['query']!, _queryMeta));
    } else if (isInserting) {
      context.missing(_queryMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('image_url')) {
      context.handle(_imageUrlMeta, imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta));
    }
    if (data.containsKey('anime_id')) {
      context.handle(_animeIdMeta, animeId.isAcceptableOrUnknown(data['anime_id']!, _animeIdMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  WebPlace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WebPlace(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      url: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      query: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}query'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      imageUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}image_url']),
      animeId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}anime_id']),
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
    );
  }

  @override
  $WebPlacesTable createAlias(String alias) {
    return $WebPlacesTable(attachedDatabase, alias);
  }
}

class WebPlace extends DataClass implements Insertable<WebPlace> {
  final String key;
  final String url;
  final String title;
  final String query;
  final String source;
  final String? imageUrl;
  final String? animeId;
  final int? workId;
  const WebPlace({
    required this.key,
    required this.url,
    required this.title,
    required this.query,
    required this.source,
    this.imageUrl,
    this.animeId,
    this.workId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['url'] = Variable<String>(url);
    map['title'] = Variable<String>(title);
    map['query'] = Variable<String>(query);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || animeId != null) {
      map['anime_id'] = Variable<String>(animeId);
    }
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    return map;
  }

  WebPlacesCompanion toCompanion(bool nullToAbsent) {
    return WebPlacesCompanion(
      key: Value(key),
      url: Value(url),
      title: Value(title),
      query: Value(query),
      source: Value(source),
      imageUrl: imageUrl == null && nullToAbsent ? const Value.absent() : Value(imageUrl),
      animeId: animeId == null && nullToAbsent ? const Value.absent() : Value(animeId),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
    );
  }

  factory WebPlace.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WebPlace(
      key: serializer.fromJson<String>(json['key']),
      url: serializer.fromJson<String>(json['url']),
      title: serializer.fromJson<String>(json['title']),
      query: serializer.fromJson<String>(json['query']),
      source: serializer.fromJson<String>(json['source']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      animeId: serializer.fromJson<String?>(json['animeId']),
      workId: serializer.fromJson<int?>(json['workId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'url': serializer.toJson<String>(url),
      'title': serializer.toJson<String>(title),
      'query': serializer.toJson<String>(query),
      'source': serializer.toJson<String>(source),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'animeId': serializer.toJson<String?>(animeId),
      'workId': serializer.toJson<int?>(workId),
    };
  }

  WebPlace copyWith({
    String? key,
    String? url,
    String? title,
    String? query,
    String? source,
    Value<String?> imageUrl = const Value.absent(),
    Value<String?> animeId = const Value.absent(),
    Value<int?> workId = const Value.absent(),
  }) => WebPlace(
    key: key ?? this.key,
    url: url ?? this.url,
    title: title ?? this.title,
    query: query ?? this.query,
    source: source ?? this.source,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    animeId: animeId.present ? animeId.value : this.animeId,
    workId: workId.present ? workId.value : this.workId,
  );
  WebPlace copyWithCompanion(WebPlacesCompanion data) {
    return WebPlace(
      key: data.key.present ? data.key.value : this.key,
      url: data.url.present ? data.url.value : this.url,
      title: data.title.present ? data.title.value : this.title,
      query: data.query.present ? data.query.value : this.query,
      source: data.source.present ? data.source.value : this.source,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      animeId: data.animeId.present ? data.animeId.value : this.animeId,
      workId: data.workId.present ? data.workId.value : this.workId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WebPlace(')
          ..write('key: $key, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('query: $query, ')
          ..write('source: $source, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('animeId: $animeId, ')
          ..write('workId: $workId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, url, title, query, source, imageUrl, animeId, workId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WebPlace &&
          other.key == this.key &&
          other.url == this.url &&
          other.title == this.title &&
          other.query == this.query &&
          other.source == this.source &&
          other.imageUrl == this.imageUrl &&
          other.animeId == this.animeId &&
          other.workId == this.workId);
}

class WebPlacesCompanion extends UpdateCompanion<WebPlace> {
  final Value<String> key;
  final Value<String> url;
  final Value<String> title;
  final Value<String> query;
  final Value<String> source;
  final Value<String?> imageUrl;
  final Value<String?> animeId;
  final Value<int?> workId;
  final Value<int> rowid;
  const WebPlacesCompanion({
    this.key = const Value.absent(),
    this.url = const Value.absent(),
    this.title = const Value.absent(),
    this.query = const Value.absent(),
    this.source = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.animeId = const Value.absent(),
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WebPlacesCompanion.insert({
    required String key,
    required String url,
    required String title,
    required String query,
    required String source,
    this.imageUrl = const Value.absent(),
    this.animeId = const Value.absent(),
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       url = Value(url),
       title = Value(title),
       query = Value(query),
       source = Value(source);
  static Insertable<WebPlace> custom({
    Expression<String>? key,
    Expression<String>? url,
    Expression<String>? title,
    Expression<String>? query,
    Expression<String>? source,
    Expression<String>? imageUrl,
    Expression<String>? animeId,
    Expression<int>? workId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (url != null) 'url': url,
      if (title != null) 'title': title,
      if (query != null) 'query': query,
      if (source != null) 'source': source,
      if (imageUrl != null) 'image_url': imageUrl,
      if (animeId != null) 'anime_id': animeId,
      if (workId != null) 'work_id': workId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WebPlacesCompanion copyWith({
    Value<String>? key,
    Value<String>? url,
    Value<String>? title,
    Value<String>? query,
    Value<String>? source,
    Value<String?>? imageUrl,
    Value<String?>? animeId,
    Value<int?>? workId,
    Value<int>? rowid,
  }) {
    return WebPlacesCompanion(
      key: key ?? this.key,
      url: url ?? this.url,
      title: title ?? this.title,
      query: query ?? this.query,
      source: source ?? this.source,
      imageUrl: imageUrl ?? this.imageUrl,
      animeId: animeId ?? this.animeId,
      workId: workId ?? this.workId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (query.present) {
      map['query'] = Variable<String>(query.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (animeId.present) {
      map['anime_id'] = Variable<String>(animeId.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WebPlacesCompanion(')
          ..write('key: $key, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('query: $query, ')
          ..write('source: $source, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('animeId: $animeId, ')
          ..write('workId: $workId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChaptersTable extends Chapters with TableInfo<$ChaptersTable, Chapter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<double> sort = GeneratedColumn<double>(
    'sort',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<String> volume = GeneratedColumn<String>(
    'volume',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _teamMeta = const VerificationMeta('team');
  @override
  late final GeneratedColumn<String> team = GeneratedColumn<String>(
    'team',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pagesMeta = const VerificationMeta('pages');
  @override
  late final GeneratedColumn<int> pages = GeneratedColumn<int>(
    'pages',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _externalUrlMeta = const VerificationMeta('externalUrl');
  @override
  late final GeneratedColumn<String> externalUrl = GeneratedColumn<String>(
    'external_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta('publishedAt');
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localDirMeta = const VerificationMeta('localDir');
  @override
  late final GeneratedColumn<String> localDir = GeneratedColumn<String>(
    'local_dir',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workId,
    source,
    language,
    number,
    sort,
    volume,
    title,
    team,
    pages,
    externalUrl,
    publishedAt,
    localDir,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapters';
  @override
  VerificationContext validateIntegrity(Insertable<Chapter> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('number')) {
      context.handle(_numberMeta, number.isAcceptableOrUnknown(data['number']!, _numberMeta));
    }
    if (data.containsKey('sort')) {
      context.handle(_sortMeta, sort.isAcceptableOrUnknown(data['sort']!, _sortMeta));
    }
    if (data.containsKey('volume')) {
      context.handle(_volumeMeta, volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta));
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    }
    if (data.containsKey('team')) {
      context.handle(_teamMeta, team.isAcceptableOrUnknown(data['team']!, _teamMeta));
    }
    if (data.containsKey('pages')) {
      context.handle(_pagesMeta, pages.isAcceptableOrUnknown(data['pages']!, _pagesMeta));
    }
    if (data.containsKey('external_url')) {
      context.handle(
        _externalUrlMeta,
        externalUrl.isAcceptableOrUnknown(data['external_url']!, _externalUrlMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(data['published_at']!, _publishedAtMeta),
      );
    }
    if (data.containsKey('local_dir')) {
      context.handle(_localDirMeta, localDir.isAcceptableOrUnknown(data['local_dir']!, _localDirMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Chapter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Chapter(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      number: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}number']),
      sort: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}sort'])!,
      volume: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}volume']),
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title']),
      team: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}team']),
      pages: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}pages'])!,
      externalUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_url'],
      ),
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      ),
      localDir: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}local_dir']),
    );
  }

  @override
  $ChaptersTable createAlias(String alias) {
    return $ChaptersTable(attachedDatabase, alias);
  }
}

class Chapter extends DataClass implements Insertable<Chapter> {
  final String id;
  final int workId;
  final String source;
  final String language;

  /// Номер строкой: «10.5», «Extra». Для порядка служит [sort].
  final String? number;
  final double sort;
  final String? volume;
  final String? title;

  /// Команда перевода: её имя показывается всегда, этого требуют условия MangaDex.
  final String? team;
  final int pages;

  /// Глава открывается только на сайте издателя.
  final String? externalUrl;
  final DateTime? publishedAt;

  /// Папка со скачанными страницами; null — главы на устройстве нет.
  final String? localDir;
  const Chapter({
    required this.id,
    required this.workId,
    required this.source,
    required this.language,
    this.number,
    required this.sort,
    this.volume,
    this.title,
    this.team,
    required this.pages,
    this.externalUrl,
    this.publishedAt,
    this.localDir,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['work_id'] = Variable<int>(workId);
    map['source'] = Variable<String>(source);
    map['language'] = Variable<String>(language);
    if (!nullToAbsent || number != null) {
      map['number'] = Variable<String>(number);
    }
    map['sort'] = Variable<double>(sort);
    if (!nullToAbsent || volume != null) {
      map['volume'] = Variable<String>(volume);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || team != null) {
      map['team'] = Variable<String>(team);
    }
    map['pages'] = Variable<int>(pages);
    if (!nullToAbsent || externalUrl != null) {
      map['external_url'] = Variable<String>(externalUrl);
    }
    if (!nullToAbsent || publishedAt != null) {
      map['published_at'] = Variable<DateTime>(publishedAt);
    }
    if (!nullToAbsent || localDir != null) {
      map['local_dir'] = Variable<String>(localDir);
    }
    return map;
  }

  ChaptersCompanion toCompanion(bool nullToAbsent) {
    return ChaptersCompanion(
      id: Value(id),
      workId: Value(workId),
      source: Value(source),
      language: Value(language),
      number: number == null && nullToAbsent ? const Value.absent() : Value(number),
      sort: Value(sort),
      volume: volume == null && nullToAbsent ? const Value.absent() : Value(volume),
      title: title == null && nullToAbsent ? const Value.absent() : Value(title),
      team: team == null && nullToAbsent ? const Value.absent() : Value(team),
      pages: Value(pages),
      externalUrl: externalUrl == null && nullToAbsent ? const Value.absent() : Value(externalUrl),
      publishedAt: publishedAt == null && nullToAbsent ? const Value.absent() : Value(publishedAt),
      localDir: localDir == null && nullToAbsent ? const Value.absent() : Value(localDir),
    );
  }

  factory Chapter.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Chapter(
      id: serializer.fromJson<String>(json['id']),
      workId: serializer.fromJson<int>(json['workId']),
      source: serializer.fromJson<String>(json['source']),
      language: serializer.fromJson<String>(json['language']),
      number: serializer.fromJson<String?>(json['number']),
      sort: serializer.fromJson<double>(json['sort']),
      volume: serializer.fromJson<String?>(json['volume']),
      title: serializer.fromJson<String?>(json['title']),
      team: serializer.fromJson<String?>(json['team']),
      pages: serializer.fromJson<int>(json['pages']),
      externalUrl: serializer.fromJson<String?>(json['externalUrl']),
      publishedAt: serializer.fromJson<DateTime?>(json['publishedAt']),
      localDir: serializer.fromJson<String?>(json['localDir']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workId': serializer.toJson<int>(workId),
      'source': serializer.toJson<String>(source),
      'language': serializer.toJson<String>(language),
      'number': serializer.toJson<String?>(number),
      'sort': serializer.toJson<double>(sort),
      'volume': serializer.toJson<String?>(volume),
      'title': serializer.toJson<String?>(title),
      'team': serializer.toJson<String?>(team),
      'pages': serializer.toJson<int>(pages),
      'externalUrl': serializer.toJson<String?>(externalUrl),
      'publishedAt': serializer.toJson<DateTime?>(publishedAt),
      'localDir': serializer.toJson<String?>(localDir),
    };
  }

  Chapter copyWith({
    String? id,
    int? workId,
    String? source,
    String? language,
    Value<String?> number = const Value.absent(),
    double? sort,
    Value<String?> volume = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> team = const Value.absent(),
    int? pages,
    Value<String?> externalUrl = const Value.absent(),
    Value<DateTime?> publishedAt = const Value.absent(),
    Value<String?> localDir = const Value.absent(),
  }) => Chapter(
    id: id ?? this.id,
    workId: workId ?? this.workId,
    source: source ?? this.source,
    language: language ?? this.language,
    number: number.present ? number.value : this.number,
    sort: sort ?? this.sort,
    volume: volume.present ? volume.value : this.volume,
    title: title.present ? title.value : this.title,
    team: team.present ? team.value : this.team,
    pages: pages ?? this.pages,
    externalUrl: externalUrl.present ? externalUrl.value : this.externalUrl,
    publishedAt: publishedAt.present ? publishedAt.value : this.publishedAt,
    localDir: localDir.present ? localDir.value : this.localDir,
  );
  Chapter copyWithCompanion(ChaptersCompanion data) {
    return Chapter(
      id: data.id.present ? data.id.value : this.id,
      workId: data.workId.present ? data.workId.value : this.workId,
      source: data.source.present ? data.source.value : this.source,
      language: data.language.present ? data.language.value : this.language,
      number: data.number.present ? data.number.value : this.number,
      sort: data.sort.present ? data.sort.value : this.sort,
      volume: data.volume.present ? data.volume.value : this.volume,
      title: data.title.present ? data.title.value : this.title,
      team: data.team.present ? data.team.value : this.team,
      pages: data.pages.present ? data.pages.value : this.pages,
      externalUrl: data.externalUrl.present ? data.externalUrl.value : this.externalUrl,
      publishedAt: data.publishedAt.present ? data.publishedAt.value : this.publishedAt,
      localDir: data.localDir.present ? data.localDir.value : this.localDir,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Chapter(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('source: $source, ')
          ..write('language: $language, ')
          ..write('number: $number, ')
          ..write('sort: $sort, ')
          ..write('volume: $volume, ')
          ..write('title: $title, ')
          ..write('team: $team, ')
          ..write('pages: $pages, ')
          ..write('externalUrl: $externalUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('localDir: $localDir')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workId,
    source,
    language,
    number,
    sort,
    volume,
    title,
    team,
    pages,
    externalUrl,
    publishedAt,
    localDir,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Chapter &&
          other.id == this.id &&
          other.workId == this.workId &&
          other.source == this.source &&
          other.language == this.language &&
          other.number == this.number &&
          other.sort == this.sort &&
          other.volume == this.volume &&
          other.title == this.title &&
          other.team == this.team &&
          other.pages == this.pages &&
          other.externalUrl == this.externalUrl &&
          other.publishedAt == this.publishedAt &&
          other.localDir == this.localDir);
}

class ChaptersCompanion extends UpdateCompanion<Chapter> {
  final Value<String> id;
  final Value<int> workId;
  final Value<String> source;
  final Value<String> language;
  final Value<String?> number;
  final Value<double> sort;
  final Value<String?> volume;
  final Value<String?> title;
  final Value<String?> team;
  final Value<int> pages;
  final Value<String?> externalUrl;
  final Value<DateTime?> publishedAt;
  final Value<String?> localDir;
  final Value<int> rowid;
  const ChaptersCompanion({
    this.id = const Value.absent(),
    this.workId = const Value.absent(),
    this.source = const Value.absent(),
    this.language = const Value.absent(),
    this.number = const Value.absent(),
    this.sort = const Value.absent(),
    this.volume = const Value.absent(),
    this.title = const Value.absent(),
    this.team = const Value.absent(),
    this.pages = const Value.absent(),
    this.externalUrl = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.localDir = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChaptersCompanion.insert({
    required String id,
    required int workId,
    required String source,
    required String language,
    this.number = const Value.absent(),
    this.sort = const Value.absent(),
    this.volume = const Value.absent(),
    this.title = const Value.absent(),
    this.team = const Value.absent(),
    this.pages = const Value.absent(),
    this.externalUrl = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.localDir = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workId = Value(workId),
       source = Value(source),
       language = Value(language);
  static Insertable<Chapter> custom({
    Expression<String>? id,
    Expression<int>? workId,
    Expression<String>? source,
    Expression<String>? language,
    Expression<String>? number,
    Expression<double>? sort,
    Expression<String>? volume,
    Expression<String>? title,
    Expression<String>? team,
    Expression<int>? pages,
    Expression<String>? externalUrl,
    Expression<DateTime>? publishedAt,
    Expression<String>? localDir,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workId != null) 'work_id': workId,
      if (source != null) 'source': source,
      if (language != null) 'language': language,
      if (number != null) 'number': number,
      if (sort != null) 'sort': sort,
      if (volume != null) 'volume': volume,
      if (title != null) 'title': title,
      if (team != null) 'team': team,
      if (pages != null) 'pages': pages,
      if (externalUrl != null) 'external_url': externalUrl,
      if (publishedAt != null) 'published_at': publishedAt,
      if (localDir != null) 'local_dir': localDir,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChaptersCompanion copyWith({
    Value<String>? id,
    Value<int>? workId,
    Value<String>? source,
    Value<String>? language,
    Value<String?>? number,
    Value<double>? sort,
    Value<String?>? volume,
    Value<String?>? title,
    Value<String?>? team,
    Value<int>? pages,
    Value<String?>? externalUrl,
    Value<DateTime?>? publishedAt,
    Value<String?>? localDir,
    Value<int>? rowid,
  }) {
    return ChaptersCompanion(
      id: id ?? this.id,
      workId: workId ?? this.workId,
      source: source ?? this.source,
      language: language ?? this.language,
      number: number ?? this.number,
      sort: sort ?? this.sort,
      volume: volume ?? this.volume,
      title: title ?? this.title,
      team: team ?? this.team,
      pages: pages ?? this.pages,
      externalUrl: externalUrl ?? this.externalUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      localDir: localDir ?? this.localDir,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (sort.present) {
      map['sort'] = Variable<double>(sort.value);
    }
    if (volume.present) {
      map['volume'] = Variable<String>(volume.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (team.present) {
      map['team'] = Variable<String>(team.value);
    }
    if (pages.present) {
      map['pages'] = Variable<int>(pages.value);
    }
    if (externalUrl.present) {
      map['external_url'] = Variable<String>(externalUrl.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (localDir.present) {
      map['local_dir'] = Variable<String>(localDir.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChaptersCompanion(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('source: $source, ')
          ..write('language: $language, ')
          ..write('number: $number, ')
          ..write('sort: $sort, ')
          ..write('volume: $volume, ')
          ..write('title: $title, ')
          ..write('team: $team, ')
          ..write('pages: $pages, ')
          ..write('externalUrl: $externalUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('localDir: $localDir, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChapterProgressTable extends ChapterProgress
    with TableInfo<$ChapterProgressTable, ChapterProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChapterProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chapterIdMeta = const VerificationMeta('chapterId');
  @override
  late final GeneratedColumn<String> chapterId = GeneratedColumn<String>(
    'chapter_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partMeta = const VerificationMeta('part');
  @override
  late final GeneratedColumn<double> part = GeneratedColumn<double>(
    'part',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta('pageCount');
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedMeta = const VerificationMeta('finished');
  @override
  late final GeneratedColumn<bool> finished = GeneratedColumn<bool>(
    'finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("finished" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [chapterId, workId, page, part, pageCount, finished, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapter_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChapterProgressData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chapter_id')) {
      context.handle(_chapterIdMeta, chapterId.isAcceptableOrUnknown(data['chapter_id']!, _chapterIdMeta));
    } else if (isInserting) {
      context.missing(_chapterIdMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('page')) {
      context.handle(_pageMeta, page.isAcceptableOrUnknown(data['page']!, _pageMeta));
    } else if (isInserting) {
      context.missing(_pageMeta);
    }
    if (data.containsKey('part')) {
      context.handle(_partMeta, part.isAcceptableOrUnknown(data['part']!, _partMeta));
    }
    if (data.containsKey('page_count')) {
      context.handle(_pageCountMeta, pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta));
    } else if (isInserting) {
      context.missing(_pageCountMeta);
    }
    if (data.containsKey('finished')) {
      context.handle(_finishedMeta, finished.isAcceptableOrUnknown(data['finished']!, _finishedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chapterId};
  @override
  ChapterProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChapterProgressData(
      chapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_id'],
      )!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      page: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}page'])!,
      part: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}part'])!,
      pageCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}page_count'])!,
      finished: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}finished'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ChapterProgressTable createAlias(String alias) {
    return $ChapterProgressTable(attachedDatabase, alias);
  }
}

class ChapterProgressData extends DataClass implements Insertable<ChapterProgressData> {
  final String chapterId;
  final int workId;
  final int page;
  final double part;
  final int pageCount;
  final bool finished;
  final DateTime updatedAt;
  const ChapterProgressData({
    required this.chapterId,
    required this.workId,
    required this.page,
    required this.part,
    required this.pageCount,
    required this.finished,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chapter_id'] = Variable<String>(chapterId);
    map['work_id'] = Variable<int>(workId);
    map['page'] = Variable<int>(page);
    map['part'] = Variable<double>(part);
    map['page_count'] = Variable<int>(pageCount);
    map['finished'] = Variable<bool>(finished);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ChapterProgressCompanion toCompanion(bool nullToAbsent) {
    return ChapterProgressCompanion(
      chapterId: Value(chapterId),
      workId: Value(workId),
      page: Value(page),
      part: Value(part),
      pageCount: Value(pageCount),
      finished: Value(finished),
      updatedAt: Value(updatedAt),
    );
  }

  factory ChapterProgressData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChapterProgressData(
      chapterId: serializer.fromJson<String>(json['chapterId']),
      workId: serializer.fromJson<int>(json['workId']),
      page: serializer.fromJson<int>(json['page']),
      part: serializer.fromJson<double>(json['part']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      finished: serializer.fromJson<bool>(json['finished']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chapterId': serializer.toJson<String>(chapterId),
      'workId': serializer.toJson<int>(workId),
      'page': serializer.toJson<int>(page),
      'part': serializer.toJson<double>(part),
      'pageCount': serializer.toJson<int>(pageCount),
      'finished': serializer.toJson<bool>(finished),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ChapterProgressData copyWith({
    String? chapterId,
    int? workId,
    int? page,
    double? part,
    int? pageCount,
    bool? finished,
    DateTime? updatedAt,
  }) => ChapterProgressData(
    chapterId: chapterId ?? this.chapterId,
    workId: workId ?? this.workId,
    page: page ?? this.page,
    part: part ?? this.part,
    pageCount: pageCount ?? this.pageCount,
    finished: finished ?? this.finished,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ChapterProgressData copyWithCompanion(ChapterProgressCompanion data) {
    return ChapterProgressData(
      chapterId: data.chapterId.present ? data.chapterId.value : this.chapterId,
      workId: data.workId.present ? data.workId.value : this.workId,
      page: data.page.present ? data.page.value : this.page,
      part: data.part.present ? data.part.value : this.part,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      finished: data.finished.present ? data.finished.value : this.finished,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChapterProgressData(')
          ..write('chapterId: $chapterId, ')
          ..write('workId: $workId, ')
          ..write('page: $page, ')
          ..write('part: $part, ')
          ..write('pageCount: $pageCount, ')
          ..write('finished: $finished, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(chapterId, workId, page, part, pageCount, finished, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChapterProgressData &&
          other.chapterId == this.chapterId &&
          other.workId == this.workId &&
          other.page == this.page &&
          other.part == this.part &&
          other.pageCount == this.pageCount &&
          other.finished == this.finished &&
          other.updatedAt == this.updatedAt);
}

class ChapterProgressCompanion extends UpdateCompanion<ChapterProgressData> {
  final Value<String> chapterId;
  final Value<int> workId;
  final Value<int> page;
  final Value<double> part;
  final Value<int> pageCount;
  final Value<bool> finished;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ChapterProgressCompanion({
    this.chapterId = const Value.absent(),
    this.workId = const Value.absent(),
    this.page = const Value.absent(),
    this.part = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.finished = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChapterProgressCompanion.insert({
    required String chapterId,
    required int workId,
    required int page,
    this.part = const Value.absent(),
    required int pageCount,
    this.finished = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : chapterId = Value(chapterId),
       workId = Value(workId),
       page = Value(page),
       pageCount = Value(pageCount);
  static Insertable<ChapterProgressData> custom({
    Expression<String>? chapterId,
    Expression<int>? workId,
    Expression<int>? page,
    Expression<double>? part,
    Expression<int>? pageCount,
    Expression<bool>? finished,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chapterId != null) 'chapter_id': chapterId,
      if (workId != null) 'work_id': workId,
      if (page != null) 'page': page,
      if (part != null) 'part': part,
      if (pageCount != null) 'page_count': pageCount,
      if (finished != null) 'finished': finished,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChapterProgressCompanion copyWith({
    Value<String>? chapterId,
    Value<int>? workId,
    Value<int>? page,
    Value<double>? part,
    Value<int>? pageCount,
    Value<bool>? finished,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ChapterProgressCompanion(
      chapterId: chapterId ?? this.chapterId,
      workId: workId ?? this.workId,
      page: page ?? this.page,
      part: part ?? this.part,
      pageCount: pageCount ?? this.pageCount,
      finished: finished ?? this.finished,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chapterId.present) {
      map['chapter_id'] = Variable<String>(chapterId.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (part.present) {
      map['part'] = Variable<double>(part.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (finished.present) {
      map['finished'] = Variable<bool>(finished.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChapterProgressCompanion(')
          ..write('chapterId: $chapterId, ')
          ..write('workId: $workId, ')
          ..write('page: $page, ')
          ..write('part: $part, ')
          ..write('pageCount: $pageCount, ')
          ..write('finished: $finished, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks with TableInfo<$BookmarksTable, Bookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _folderMeta = const VerificationMeta('folder');
  @override
  late final GeneratedColumn<String> folder = GeneratedColumn<String>(
    'folder',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, target, title, folder, note, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(Insertable<Bookmark> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('target')) {
      context.handle(_targetMeta, target.isAcceptableOrUnknown(data['target']!, _targetMeta));
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('folder')) {
      context.handle(_folderMeta, folder.isAcceptableOrUnknown(data['folder']!, _folderMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kind, target},
  ];
  @override
  Bookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bookmark(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      target: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}target'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      folder: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}folder'])!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class Bookmark extends DataClass implements Insertable<Bookmark> {
  final int id;

  /// web, chapter, book.
  final String kind;

  /// Адрес страницы либо маршрут внутри приложения.
  final String target;
  final String title;
  final String folder;
  final String? note;
  final DateTime createdAt;
  const Bookmark({
    required this.id,
    required this.kind,
    required this.target,
    required this.title,
    required this.folder,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['target'] = Variable<String>(target);
    map['title'] = Variable<String>(title);
    map['folder'] = Variable<String>(folder);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      kind: Value(kind),
      target: Value(target),
      title: Value(title),
      folder: Value(folder),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Bookmark.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bookmark(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      target: serializer.fromJson<String>(json['target']),
      title: serializer.fromJson<String>(json['title']),
      folder: serializer.fromJson<String>(json['folder']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'target': serializer.toJson<String>(target),
      'title': serializer.toJson<String>(title),
      'folder': serializer.toJson<String>(folder),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Bookmark copyWith({
    int? id,
    String? kind,
    String? target,
    String? title,
    String? folder,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
  }) => Bookmark(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    target: target ?? this.target,
    title: title ?? this.title,
    folder: folder ?? this.folder,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  Bookmark copyWithCompanion(BookmarksCompanion data) {
    return Bookmark(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      target: data.target.present ? data.target.value : this.target,
      title: data.title.present ? data.title.value : this.title,
      folder: data.folder.present ? data.folder.value : this.folder,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bookmark(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('title: $title, ')
          ..write('folder: $folder, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, target, title, folder, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bookmark &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.target == this.target &&
          other.title == this.title &&
          other.folder == this.folder &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class BookmarksCompanion extends UpdateCompanion<Bookmark> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> target;
  final Value<String> title;
  final Value<String> folder;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.title = const Value.absent(),
    this.folder = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String target,
    required String title,
    this.folder = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : kind = Value(kind),
       target = Value(target),
       title = Value(title);
  static Insertable<Bookmark> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? target,
    Expression<String>? title,
    Expression<String>? folder,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (target != null) 'target': target,
      if (title != null) 'title': title,
      if (folder != null) 'folder': folder,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? target,
    Value<String>? title,
    Value<String>? folder,
    Value<String?>? note,
    Value<DateTime>? createdAt,
  }) {
    return BookmarksCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      target: target ?? this.target,
      title: title ?? this.title,
      folder: folder ?? this.folder,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('title: $title, ')
          ..write('folder: $folder, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $WebHistoryTable extends WebHistory with TableInfo<$WebHistoryTable, WebHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WebHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _visitedAtMeta = const VerificationMeta('visitedAt');
  @override
  late final GeneratedColumn<DateTime> visitedAt = GeneratedColumn<DateTime>(
    'visited_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [url, title, visitedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'web_history';
  @override
  VerificationContext validateIntegrity(Insertable<WebHistoryData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(_urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('visited_at')) {
      context.handle(_visitedAtMeta, visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  WebHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WebHistoryData(
      url: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visited_at'],
      )!,
    );
  }

  @override
  $WebHistoryTable createAlias(String alias) {
    return $WebHistoryTable(attachedDatabase, alias);
  }
}

class WebHistoryData extends DataClass implements Insertable<WebHistoryData> {
  final String url;
  final String title;
  final DateTime visitedAt;
  const WebHistoryData({required this.url, required this.title, required this.visitedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['title'] = Variable<String>(title);
    map['visited_at'] = Variable<DateTime>(visitedAt);
    return map;
  }

  WebHistoryCompanion toCompanion(bool nullToAbsent) {
    return WebHistoryCompanion(url: Value(url), title: Value(title), visitedAt: Value(visitedAt));
  }

  factory WebHistoryData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WebHistoryData(
      url: serializer.fromJson<String>(json['url']),
      title: serializer.fromJson<String>(json['title']),
      visitedAt: serializer.fromJson<DateTime>(json['visitedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'title': serializer.toJson<String>(title),
      'visitedAt': serializer.toJson<DateTime>(visitedAt),
    };
  }

  WebHistoryData copyWith({String? url, String? title, DateTime? visitedAt}) => WebHistoryData(
    url: url ?? this.url,
    title: title ?? this.title,
    visitedAt: visitedAt ?? this.visitedAt,
  );
  WebHistoryData copyWithCompanion(WebHistoryCompanion data) {
    return WebHistoryData(
      url: data.url.present ? data.url.value : this.url,
      title: data.title.present ? data.title.value : this.title,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WebHistoryData(')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('visitedAt: $visitedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(url, title, visitedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WebHistoryData &&
          other.url == this.url &&
          other.title == this.title &&
          other.visitedAt == this.visitedAt);
}

class WebHistoryCompanion extends UpdateCompanion<WebHistoryData> {
  final Value<String> url;
  final Value<String> title;
  final Value<DateTime> visitedAt;
  final Value<int> rowid;
  const WebHistoryCompanion({
    this.url = const Value.absent(),
    this.title = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WebHistoryCompanion.insert({
    required String url,
    required String title,
    this.visitedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       title = Value(title);
  static Insertable<WebHistoryData> custom({
    Expression<String>? url,
    Expression<String>? title,
    Expression<DateTime>? visitedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (title != null) 'title': title,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WebHistoryCompanion copyWith({
    Value<String>? url,
    Value<String>? title,
    Value<DateTime>? visitedAt,
    Value<int>? rowid,
  }) {
    return WebHistoryCompanion(
      url: url ?? this.url,
      title: title ?? this.title,
      visitedAt: visitedAt ?? this.visitedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<DateTime>(visitedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WebHistoryCompanion(')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DubProjectsTable extends DubProjects with TableInfo<$DubProjectsTable, DubProject> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DubProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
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
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, language, workId, data, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dub_projects';
  @override
  VerificationContext validateIntegrity(Insertable<DubProject> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    if (data.containsKey('data')) {
      context.handle(_dataMeta, this.data.isAcceptableOrUnknown(data['data']!, _dataMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DubProject map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DubProject(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
      data: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DubProjectsTable createAlias(String alias) {
    return $DubProjectsTable(attachedDatabase, alias);
  }
}

class DubProject extends DataClass implements Insertable<DubProject> {
  final int id;
  final String title;
  final String language;
  final int? workId;
  final String data;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DubProject({
    required this.id,
    required this.title,
    required this.language,
    this.workId,
    required this.data,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['language'] = Variable<String>(language);
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    map['data'] = Variable<String>(data);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DubProjectsCompanion toCompanion(bool nullToAbsent) {
    return DubProjectsCompanion(
      id: Value(id),
      title: Value(title),
      language: Value(language),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
      data: Value(data),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DubProject.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DubProject(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      language: serializer.fromJson<String>(json['language']),
      workId: serializer.fromJson<int?>(json['workId']),
      data: serializer.fromJson<String>(json['data']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'language': serializer.toJson<String>(language),
      'workId': serializer.toJson<int?>(workId),
      'data': serializer.toJson<String>(data),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DubProject copyWith({
    int? id,
    String? title,
    String? language,
    Value<int?> workId = const Value.absent(),
    String? data,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DubProject(
    id: id ?? this.id,
    title: title ?? this.title,
    language: language ?? this.language,
    workId: workId.present ? workId.value : this.workId,
    data: data ?? this.data,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DubProject copyWithCompanion(DubProjectsCompanion data) {
    return DubProject(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      language: data.language.present ? data.language.value : this.language,
      workId: data.workId.present ? data.workId.value : this.workId,
      data: data.data.present ? data.data.value : this.data,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DubProject(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('workId: $workId, ')
          ..write('data: $data, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, language, workId, data, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DubProject &&
          other.id == this.id &&
          other.title == this.title &&
          other.language == this.language &&
          other.workId == this.workId &&
          other.data == this.data &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DubProjectsCompanion extends UpdateCompanion<DubProject> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> language;
  final Value<int?> workId;
  final Value<String> data;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const DubProjectsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.language = const Value.absent(),
    this.workId = const Value.absent(),
    this.data = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DubProjectsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String language,
    this.workId = const Value.absent(),
    this.data = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : title = Value(title),
       language = Value(language);
  static Insertable<DubProject> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? language,
    Expression<int>? workId,
    Expression<String>? data,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (language != null) 'language': language,
      if (workId != null) 'work_id': workId,
      if (data != null) 'data': data,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DubProjectsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? language,
    Value<int?>? workId,
    Value<String>? data,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return DubProjectsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      language: language ?? this.language,
      workId: workId ?? this.workId,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DubProjectsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('workId: $workId, ')
          ..write('data: $data, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ChannelsTable extends Channels with TableInfo<$ChannelsTable, Channel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChannelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _handleMeta = const VerificationMeta('handle');
  @override
  late final GeneratedColumn<String> handle = GeneratedColumn<String>(
    'handle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avatarUrlMeta = const VerificationMeta('avatarUrl');
  @override
  late final GeneratedColumn<String> avatarUrl = GeneratedColumn<String>(
    'avatar_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ru'),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tracked'),
  );
  static const VerificationMeta _contentTypeMeta = const VerificationMeta('contentType');
  @override
  late final GeneratedColumn<String> contentType = GeneratedColumn<String>(
    'content_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dubScoreMeta = const VerificationMeta('dubScore');
  @override
  late final GeneratedColumn<double> dubScore = GeneratedColumn<double>(
    'dub_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta('favorite');
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("favorite" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _notifyMeta = const VerificationMeta('notify');
  @override
  late final GeneratedColumn<bool> notify = GeneratedColumn<bool>(
    'notify',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("notify" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _uploadsPlaylistMeta = const VerificationMeta('uploadsPlaylist');
  @override
  late final GeneratedColumn<String> uploadsPlaylist = GeneratedColumn<String>(
    'uploads_playlist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subscriberCountMeta = const VerificationMeta('subscriberCount');
  @override
  late final GeneratedColumn<int> subscriberCount = GeneratedColumn<int>(
    'subscriber_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastVideoAtMeta = const VerificationMeta('lastVideoAt');
  @override
  late final GeneratedColumn<DateTime> lastVideoAt = GeneratedColumn<DateTime>(
    'last_video_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta('checkedAt');
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backfillTokenMeta = const VerificationMeta('backfillToken');
  @override
  late final GeneratedColumn<String> backfillToken = GeneratedColumn<String>(
    'backfill_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    handle,
    avatarUrl,
    description,
    language,
    state,
    contentType,
    dubScore,
    favorite,
    notify,
    uploadsPlaylist,
    subscriberCount,
    lastVideoAt,
    checkedAt,
    lastError,
    backfillToken,
    addedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'channels';
  @override
  VerificationContext validateIntegrity(Insertable<Channel> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('handle')) {
      context.handle(_handleMeta, handle.isAcceptableOrUnknown(data['handle']!, _handleMeta));
    }
    if (data.containsKey('avatar_url')) {
      context.handle(_avatarUrlMeta, avatarUrl.isAcceptableOrUnknown(data['avatar_url']!, _avatarUrlMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    }
    if (data.containsKey('state')) {
      context.handle(_stateMeta, state.isAcceptableOrUnknown(data['state']!, _stateMeta));
    }
    if (data.containsKey('content_type')) {
      context.handle(
        _contentTypeMeta,
        contentType.isAcceptableOrUnknown(data['content_type']!, _contentTypeMeta),
      );
    }
    if (data.containsKey('dub_score')) {
      context.handle(_dubScoreMeta, dubScore.isAcceptableOrUnknown(data['dub_score']!, _dubScoreMeta));
    }
    if (data.containsKey('favorite')) {
      context.handle(_favoriteMeta, favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta));
    }
    if (data.containsKey('notify')) {
      context.handle(_notifyMeta, notify.isAcceptableOrUnknown(data['notify']!, _notifyMeta));
    }
    if (data.containsKey('uploads_playlist')) {
      context.handle(
        _uploadsPlaylistMeta,
        uploadsPlaylist.isAcceptableOrUnknown(data['uploads_playlist']!, _uploadsPlaylistMeta),
      );
    }
    if (data.containsKey('subscriber_count')) {
      context.handle(
        _subscriberCountMeta,
        subscriberCount.isAcceptableOrUnknown(data['subscriber_count']!, _subscriberCountMeta),
      );
    }
    if (data.containsKey('last_video_at')) {
      context.handle(
        _lastVideoAtMeta,
        lastVideoAt.isAcceptableOrUnknown(data['last_video_at']!, _lastVideoAtMeta),
      );
    }
    if (data.containsKey('checked_at')) {
      context.handle(_checkedAtMeta, checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta, lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('backfill_token')) {
      context.handle(
        _backfillTokenMeta,
        backfillToken.isAcceptableOrUnknown(data['backfill_token']!, _backfillTokenMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Channel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Channel(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      handle: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}handle']),
      avatarUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}avatar_url']),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      state: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      contentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_type'],
      ),
      dubScore: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}dub_score']),
      favorite: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}favorite'])!,
      notify: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}notify'])!,
      uploadsPlaylist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uploads_playlist'],
      ),
      subscriberCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscriber_count'],
      ),
      lastVideoAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_video_at'],
      ),
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      backfillToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backfill_token'],
      ),
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $ChannelsTable createAlias(String alias) {
    return $ChannelsTable(attachedDatabase, alias);
  }
}

class Channel extends DataClass implements Insertable<Channel> {
  final String id;
  final String title;
  final String? handle;
  final String? avatarUrl;
  final String? description;
  final String language;

  /// candidate — найден поиском, tracked — отслеживается, ignored — скрыт.
  final String state;
  final String? contentType;
  final double? dubScore;
  final bool favorite;
  final bool notify;
  final String? uploadsPlaylist;
  final int? subscriberCount;
  final DateTime? lastVideoAt;
  final DateTime? checkedAt;
  final String? lastError;

  /// Токен страницы, с которой продолжать загрузку старых видео; '' — всё загружено.
  final String? backfillToken;
  final DateTime addedAt;
  const Channel({
    required this.id,
    required this.title,
    this.handle,
    this.avatarUrl,
    this.description,
    required this.language,
    required this.state,
    this.contentType,
    this.dubScore,
    required this.favorite,
    required this.notify,
    this.uploadsPlaylist,
    this.subscriberCount,
    this.lastVideoAt,
    this.checkedAt,
    this.lastError,
    this.backfillToken,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || handle != null) {
      map['handle'] = Variable<String>(handle);
    }
    if (!nullToAbsent || avatarUrl != null) {
      map['avatar_url'] = Variable<String>(avatarUrl);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['language'] = Variable<String>(language);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || contentType != null) {
      map['content_type'] = Variable<String>(contentType);
    }
    if (!nullToAbsent || dubScore != null) {
      map['dub_score'] = Variable<double>(dubScore);
    }
    map['favorite'] = Variable<bool>(favorite);
    map['notify'] = Variable<bool>(notify);
    if (!nullToAbsent || uploadsPlaylist != null) {
      map['uploads_playlist'] = Variable<String>(uploadsPlaylist);
    }
    if (!nullToAbsent || subscriberCount != null) {
      map['subscriber_count'] = Variable<int>(subscriberCount);
    }
    if (!nullToAbsent || lastVideoAt != null) {
      map['last_video_at'] = Variable<DateTime>(lastVideoAt);
    }
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<DateTime>(checkedAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || backfillToken != null) {
      map['backfill_token'] = Variable<String>(backfillToken);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  ChannelsCompanion toCompanion(bool nullToAbsent) {
    return ChannelsCompanion(
      id: Value(id),
      title: Value(title),
      handle: handle == null && nullToAbsent ? const Value.absent() : Value(handle),
      avatarUrl: avatarUrl == null && nullToAbsent ? const Value.absent() : Value(avatarUrl),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      language: Value(language),
      state: Value(state),
      contentType: contentType == null && nullToAbsent ? const Value.absent() : Value(contentType),
      dubScore: dubScore == null && nullToAbsent ? const Value.absent() : Value(dubScore),
      favorite: Value(favorite),
      notify: Value(notify),
      uploadsPlaylist: uploadsPlaylist == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadsPlaylist),
      subscriberCount: subscriberCount == null && nullToAbsent
          ? const Value.absent()
          : Value(subscriberCount),
      lastVideoAt: lastVideoAt == null && nullToAbsent ? const Value.absent() : Value(lastVideoAt),
      checkedAt: checkedAt == null && nullToAbsent ? const Value.absent() : Value(checkedAt),
      lastError: lastError == null && nullToAbsent ? const Value.absent() : Value(lastError),
      backfillToken: backfillToken == null && nullToAbsent ? const Value.absent() : Value(backfillToken),
      addedAt: Value(addedAt),
    );
  }

  factory Channel.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Channel(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      handle: serializer.fromJson<String?>(json['handle']),
      avatarUrl: serializer.fromJson<String?>(json['avatarUrl']),
      description: serializer.fromJson<String?>(json['description']),
      language: serializer.fromJson<String>(json['language']),
      state: serializer.fromJson<String>(json['state']),
      contentType: serializer.fromJson<String?>(json['contentType']),
      dubScore: serializer.fromJson<double?>(json['dubScore']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      notify: serializer.fromJson<bool>(json['notify']),
      uploadsPlaylist: serializer.fromJson<String?>(json['uploadsPlaylist']),
      subscriberCount: serializer.fromJson<int?>(json['subscriberCount']),
      lastVideoAt: serializer.fromJson<DateTime?>(json['lastVideoAt']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      backfillToken: serializer.fromJson<String?>(json['backfillToken']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'handle': serializer.toJson<String?>(handle),
      'avatarUrl': serializer.toJson<String?>(avatarUrl),
      'description': serializer.toJson<String?>(description),
      'language': serializer.toJson<String>(language),
      'state': serializer.toJson<String>(state),
      'contentType': serializer.toJson<String?>(contentType),
      'dubScore': serializer.toJson<double?>(dubScore),
      'favorite': serializer.toJson<bool>(favorite),
      'notify': serializer.toJson<bool>(notify),
      'uploadsPlaylist': serializer.toJson<String?>(uploadsPlaylist),
      'subscriberCount': serializer.toJson<int?>(subscriberCount),
      'lastVideoAt': serializer.toJson<DateTime?>(lastVideoAt),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'lastError': serializer.toJson<String?>(lastError),
      'backfillToken': serializer.toJson<String?>(backfillToken),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  Channel copyWith({
    String? id,
    String? title,
    Value<String?> handle = const Value.absent(),
    Value<String?> avatarUrl = const Value.absent(),
    Value<String?> description = const Value.absent(),
    String? language,
    String? state,
    Value<String?> contentType = const Value.absent(),
    Value<double?> dubScore = const Value.absent(),
    bool? favorite,
    bool? notify,
    Value<String?> uploadsPlaylist = const Value.absent(),
    Value<int?> subscriberCount = const Value.absent(),
    Value<DateTime?> lastVideoAt = const Value.absent(),
    Value<DateTime?> checkedAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    Value<String?> backfillToken = const Value.absent(),
    DateTime? addedAt,
  }) => Channel(
    id: id ?? this.id,
    title: title ?? this.title,
    handle: handle.present ? handle.value : this.handle,
    avatarUrl: avatarUrl.present ? avatarUrl.value : this.avatarUrl,
    description: description.present ? description.value : this.description,
    language: language ?? this.language,
    state: state ?? this.state,
    contentType: contentType.present ? contentType.value : this.contentType,
    dubScore: dubScore.present ? dubScore.value : this.dubScore,
    favorite: favorite ?? this.favorite,
    notify: notify ?? this.notify,
    uploadsPlaylist: uploadsPlaylist.present ? uploadsPlaylist.value : this.uploadsPlaylist,
    subscriberCount: subscriberCount.present ? subscriberCount.value : this.subscriberCount,
    lastVideoAt: lastVideoAt.present ? lastVideoAt.value : this.lastVideoAt,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    backfillToken: backfillToken.present ? backfillToken.value : this.backfillToken,
    addedAt: addedAt ?? this.addedAt,
  );
  Channel copyWithCompanion(ChannelsCompanion data) {
    return Channel(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      handle: data.handle.present ? data.handle.value : this.handle,
      avatarUrl: data.avatarUrl.present ? data.avatarUrl.value : this.avatarUrl,
      description: data.description.present ? data.description.value : this.description,
      language: data.language.present ? data.language.value : this.language,
      state: data.state.present ? data.state.value : this.state,
      contentType: data.contentType.present ? data.contentType.value : this.contentType,
      dubScore: data.dubScore.present ? data.dubScore.value : this.dubScore,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      notify: data.notify.present ? data.notify.value : this.notify,
      uploadsPlaylist: data.uploadsPlaylist.present ? data.uploadsPlaylist.value : this.uploadsPlaylist,
      subscriberCount: data.subscriberCount.present ? data.subscriberCount.value : this.subscriberCount,
      lastVideoAt: data.lastVideoAt.present ? data.lastVideoAt.value : this.lastVideoAt,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      backfillToken: data.backfillToken.present ? data.backfillToken.value : this.backfillToken,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Channel(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('handle: $handle, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('description: $description, ')
          ..write('language: $language, ')
          ..write('state: $state, ')
          ..write('contentType: $contentType, ')
          ..write('dubScore: $dubScore, ')
          ..write('favorite: $favorite, ')
          ..write('notify: $notify, ')
          ..write('uploadsPlaylist: $uploadsPlaylist, ')
          ..write('subscriberCount: $subscriberCount, ')
          ..write('lastVideoAt: $lastVideoAt, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('lastError: $lastError, ')
          ..write('backfillToken: $backfillToken, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    handle,
    avatarUrl,
    description,
    language,
    state,
    contentType,
    dubScore,
    favorite,
    notify,
    uploadsPlaylist,
    subscriberCount,
    lastVideoAt,
    checkedAt,
    lastError,
    backfillToken,
    addedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Channel &&
          other.id == this.id &&
          other.title == this.title &&
          other.handle == this.handle &&
          other.avatarUrl == this.avatarUrl &&
          other.description == this.description &&
          other.language == this.language &&
          other.state == this.state &&
          other.contentType == this.contentType &&
          other.dubScore == this.dubScore &&
          other.favorite == this.favorite &&
          other.notify == this.notify &&
          other.uploadsPlaylist == this.uploadsPlaylist &&
          other.subscriberCount == this.subscriberCount &&
          other.lastVideoAt == this.lastVideoAt &&
          other.checkedAt == this.checkedAt &&
          other.lastError == this.lastError &&
          other.backfillToken == this.backfillToken &&
          other.addedAt == this.addedAt);
}

class ChannelsCompanion extends UpdateCompanion<Channel> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> handle;
  final Value<String?> avatarUrl;
  final Value<String?> description;
  final Value<String> language;
  final Value<String> state;
  final Value<String?> contentType;
  final Value<double?> dubScore;
  final Value<bool> favorite;
  final Value<bool> notify;
  final Value<String?> uploadsPlaylist;
  final Value<int?> subscriberCount;
  final Value<DateTime?> lastVideoAt;
  final Value<DateTime?> checkedAt;
  final Value<String?> lastError;
  final Value<String?> backfillToken;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const ChannelsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.handle = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.description = const Value.absent(),
    this.language = const Value.absent(),
    this.state = const Value.absent(),
    this.contentType = const Value.absent(),
    this.dubScore = const Value.absent(),
    this.favorite = const Value.absent(),
    this.notify = const Value.absent(),
    this.uploadsPlaylist = const Value.absent(),
    this.subscriberCount = const Value.absent(),
    this.lastVideoAt = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.backfillToken = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChannelsCompanion.insert({
    required String id,
    required String title,
    this.handle = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.description = const Value.absent(),
    this.language = const Value.absent(),
    this.state = const Value.absent(),
    this.contentType = const Value.absent(),
    this.dubScore = const Value.absent(),
    this.favorite = const Value.absent(),
    this.notify = const Value.absent(),
    this.uploadsPlaylist = const Value.absent(),
    this.subscriberCount = const Value.absent(),
    this.lastVideoAt = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.backfillToken = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title);
  static Insertable<Channel> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? handle,
    Expression<String>? avatarUrl,
    Expression<String>? description,
    Expression<String>? language,
    Expression<String>? state,
    Expression<String>? contentType,
    Expression<double>? dubScore,
    Expression<bool>? favorite,
    Expression<bool>? notify,
    Expression<String>? uploadsPlaylist,
    Expression<int>? subscriberCount,
    Expression<DateTime>? lastVideoAt,
    Expression<DateTime>? checkedAt,
    Expression<String>? lastError,
    Expression<String>? backfillToken,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (handle != null) 'handle': handle,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (description != null) 'description': description,
      if (language != null) 'language': language,
      if (state != null) 'state': state,
      if (contentType != null) 'content_type': contentType,
      if (dubScore != null) 'dub_score': dubScore,
      if (favorite != null) 'favorite': favorite,
      if (notify != null) 'notify': notify,
      if (uploadsPlaylist != null) 'uploads_playlist': uploadsPlaylist,
      if (subscriberCount != null) 'subscriber_count': subscriberCount,
      if (lastVideoAt != null) 'last_video_at': lastVideoAt,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (lastError != null) 'last_error': lastError,
      if (backfillToken != null) 'backfill_token': backfillToken,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChannelsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? handle,
    Value<String?>? avatarUrl,
    Value<String?>? description,
    Value<String>? language,
    Value<String>? state,
    Value<String?>? contentType,
    Value<double?>? dubScore,
    Value<bool>? favorite,
    Value<bool>? notify,
    Value<String?>? uploadsPlaylist,
    Value<int?>? subscriberCount,
    Value<DateTime?>? lastVideoAt,
    Value<DateTime?>? checkedAt,
    Value<String?>? lastError,
    Value<String?>? backfillToken,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return ChannelsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      handle: handle ?? this.handle,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      description: description ?? this.description,
      language: language ?? this.language,
      state: state ?? this.state,
      contentType: contentType ?? this.contentType,
      dubScore: dubScore ?? this.dubScore,
      favorite: favorite ?? this.favorite,
      notify: notify ?? this.notify,
      uploadsPlaylist: uploadsPlaylist ?? this.uploadsPlaylist,
      subscriberCount: subscriberCount ?? this.subscriberCount,
      lastVideoAt: lastVideoAt ?? this.lastVideoAt,
      checkedAt: checkedAt ?? this.checkedAt,
      lastError: lastError ?? this.lastError,
      backfillToken: backfillToken ?? this.backfillToken,
      addedAt: addedAt ?? this.addedAt,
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
    if (handle.present) {
      map['handle'] = Variable<String>(handle.value);
    }
    if (avatarUrl.present) {
      map['avatar_url'] = Variable<String>(avatarUrl.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (contentType.present) {
      map['content_type'] = Variable<String>(contentType.value);
    }
    if (dubScore.present) {
      map['dub_score'] = Variable<double>(dubScore.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (notify.present) {
      map['notify'] = Variable<bool>(notify.value);
    }
    if (uploadsPlaylist.present) {
      map['uploads_playlist'] = Variable<String>(uploadsPlaylist.value);
    }
    if (subscriberCount.present) {
      map['subscriber_count'] = Variable<int>(subscriberCount.value);
    }
    if (lastVideoAt.present) {
      map['last_video_at'] = Variable<DateTime>(lastVideoAt.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (backfillToken.present) {
      map['backfill_token'] = Variable<String>(backfillToken.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChannelsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('handle: $handle, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('description: $description, ')
          ..write('language: $language, ')
          ..write('state: $state, ')
          ..write('contentType: $contentType, ')
          ..write('dubScore: $dubScore, ')
          ..write('favorite: $favorite, ')
          ..write('notify: $notify, ')
          ..write('uploadsPlaylist: $uploadsPlaylist, ')
          ..write('subscriberCount: $subscriberCount, ')
          ..write('lastVideoAt: $lastVideoAt, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('lastError: $lastError, ')
          ..write('backfillToken: $backfillToken, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VideosTable extends Videos with TableInfo<$VideosTable, Video> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VideosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelIdMeta = const VerificationMeta('channelId');
  @override
  late final GeneratedColumn<String> channelId = GeneratedColumn<String>(
    'channel_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES channels (id) ON DELETE CASCADE'),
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbnailUrlMeta = const VerificationMeta('thumbnailUrl');
  @override
  late final GeneratedColumn<String> thumbnailUrl = GeneratedColumn<String>(
    'thumbnail_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta('publishedAt');
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta('durationSec');
  @override
  late final GeneratedColumn<int> durationSec = GeneratedColumn<int>(
    'duration_sec',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _viewCountMeta = const VerificationMeta('viewCount');
  @override
  late final GeneratedColumn<int> viewCount = GeneratedColumn<int>(
    'view_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _embeddableMeta = const VerificationMeta('embeddable');
  @override
  late final GeneratedColumn<bool> embeddable = GeneratedColumn<bool>(
    'embeddable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("embeddable" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _removedMeta = const VerificationMeta('removed');
  @override
  late final GeneratedColumn<bool> removed = GeneratedColumn<bool>(
    'removed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("removed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta('fetchedAt');
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dub'),
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ru'),
  );
  static const VerificationMeta _parsedTitleMeta = const VerificationMeta('parsedTitle');
  @override
  late final GeneratedColumn<String> parsedTitle = GeneratedColumn<String>(
    'parsed_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chapterFromMeta = const VerificationMeta('chapterFrom');
  @override
  late final GeneratedColumn<double> chapterFrom = GeneratedColumn<double>(
    'chapter_from',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chapterToMeta = const VerificationMeta('chapterTo');
  @override
  late final GeneratedColumn<double> chapterTo = GeneratedColumn<double>(
    'chapter_to',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seasonMeta = const VerificationMeta('season');
  @override
  late final GeneratedColumn<int> season = GeneratedColumn<int>(
    'season',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _partMeta = const VerificationMeta('part');
  @override
  late final GeneratedColumn<int> part = GeneratedColumn<int>(
    'part',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _suggestedWorkIdMeta = const VerificationMeta('suggestedWorkId');
  @override
  late final GeneratedColumn<int> suggestedWorkId = GeneratedColumn<int>(
    'suggested_work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manualMeta = const VerificationMeta('manual');
  @override
  late final GeneratedColumn<bool> manual = GeneratedColumn<bool>(
    'manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("manual" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    channelId,
    title,
    description,
    thumbnailUrl,
    publishedAt,
    durationSec,
    viewCount,
    embeddable,
    removed,
    fetchedAt,
    type,
    language,
    parsedTitle,
    chapterFrom,
    chapterTo,
    season,
    part,
    workId,
    suggestedWorkId,
    confidence,
    manual,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'videos';
  @override
  VerificationContext validateIntegrity(Insertable<Video> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('channel_id')) {
      context.handle(_channelIdMeta, channelId.isAcceptableOrUnknown(data['channel_id']!, _channelIdMeta));
    } else if (isInserting) {
      context.missing(_channelIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('thumbnail_url')) {
      context.handle(
        _thumbnailUrlMeta,
        thumbnailUrl.isAcceptableOrUnknown(data['thumbnail_url']!, _thumbnailUrlMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(data['published_at']!, _publishedAtMeta),
      );
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(data['duration_sec']!, _durationSecMeta),
      );
    }
    if (data.containsKey('view_count')) {
      context.handle(_viewCountMeta, viewCount.isAcceptableOrUnknown(data['view_count']!, _viewCountMeta));
    }
    if (data.containsKey('embeddable')) {
      context.handle(_embeddableMeta, embeddable.isAcceptableOrUnknown(data['embeddable']!, _embeddableMeta));
    }
    if (data.containsKey('removed')) {
      context.handle(_removedMeta, removed.isAcceptableOrUnknown(data['removed']!, _removedMeta));
    }
    if (data.containsKey('fetched_at')) {
      context.handle(_fetchedAtMeta, fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta));
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    }
    if (data.containsKey('parsed_title')) {
      context.handle(
        _parsedTitleMeta,
        parsedTitle.isAcceptableOrUnknown(data['parsed_title']!, _parsedTitleMeta),
      );
    }
    if (data.containsKey('chapter_from')) {
      context.handle(
        _chapterFromMeta,
        chapterFrom.isAcceptableOrUnknown(data['chapter_from']!, _chapterFromMeta),
      );
    }
    if (data.containsKey('chapter_to')) {
      context.handle(_chapterToMeta, chapterTo.isAcceptableOrUnknown(data['chapter_to']!, _chapterToMeta));
    }
    if (data.containsKey('season')) {
      context.handle(_seasonMeta, season.isAcceptableOrUnknown(data['season']!, _seasonMeta));
    }
    if (data.containsKey('part')) {
      context.handle(_partMeta, part.isAcceptableOrUnknown(data['part']!, _partMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    if (data.containsKey('suggested_work_id')) {
      context.handle(
        _suggestedWorkIdMeta,
        suggestedWorkId.isAcceptableOrUnknown(data['suggested_work_id']!, _suggestedWorkIdMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(_confidenceMeta, confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta));
    }
    if (data.containsKey('manual')) {
      context.handle(_manualMeta, manual.isAcceptableOrUnknown(data['manual']!, _manualMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Video map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Video(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      channelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel_id'],
      )!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      thumbnailUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_url'],
      ),
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      ),
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_sec'],
      ),
      viewCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}view_count']),
      embeddable: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}embeddable'])!,
      removed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}removed'])!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      parsedTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parsed_title'],
      ),
      chapterFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}chapter_from'],
      ),
      chapterTo: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}chapter_to']),
      season: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}season']),
      part: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}part']),
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
      suggestedWorkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}suggested_work_id'],
      ),
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      ),
      manual: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}manual'])!,
    );
  }

  @override
  $VideosTable createAlias(String alias) {
    return $VideosTable(attachedDatabase, alias);
  }
}

class Video extends DataClass implements Insertable<Video> {
  final String id;
  final String channelId;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final DateTime? publishedAt;
  final int? durationSec;
  final int? viewCount;
  final bool embeddable;
  final bool removed;
  final DateTime fetchedAt;

  /// dub, recap, review, other.
  final String type;
  final String language;
  final String? parsedTitle;
  final double? chapterFrom;
  final double? chapterTo;
  final int? season;
  final int? part;

  /// Произведение; null — не сопоставлено.
  final int? workId;

  /// Предложенное произведение при средней уверенности.
  final int? suggestedWorkId;
  final double? confidence;

  /// Правка пользователя: автоматическое сопоставление её не меняет.
  final bool manual;
  const Video({
    required this.id,
    required this.channelId,
    required this.title,
    this.description,
    this.thumbnailUrl,
    this.publishedAt,
    this.durationSec,
    this.viewCount,
    required this.embeddable,
    required this.removed,
    required this.fetchedAt,
    required this.type,
    required this.language,
    this.parsedTitle,
    this.chapterFrom,
    this.chapterTo,
    this.season,
    this.part,
    this.workId,
    this.suggestedWorkId,
    this.confidence,
    required this.manual,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['channel_id'] = Variable<String>(channelId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || thumbnailUrl != null) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl);
    }
    if (!nullToAbsent || publishedAt != null) {
      map['published_at'] = Variable<DateTime>(publishedAt);
    }
    if (!nullToAbsent || durationSec != null) {
      map['duration_sec'] = Variable<int>(durationSec);
    }
    if (!nullToAbsent || viewCount != null) {
      map['view_count'] = Variable<int>(viewCount);
    }
    map['embeddable'] = Variable<bool>(embeddable);
    map['removed'] = Variable<bool>(removed);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    map['type'] = Variable<String>(type);
    map['language'] = Variable<String>(language);
    if (!nullToAbsent || parsedTitle != null) {
      map['parsed_title'] = Variable<String>(parsedTitle);
    }
    if (!nullToAbsent || chapterFrom != null) {
      map['chapter_from'] = Variable<double>(chapterFrom);
    }
    if (!nullToAbsent || chapterTo != null) {
      map['chapter_to'] = Variable<double>(chapterTo);
    }
    if (!nullToAbsent || season != null) {
      map['season'] = Variable<int>(season);
    }
    if (!nullToAbsent || part != null) {
      map['part'] = Variable<int>(part);
    }
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    if (!nullToAbsent || suggestedWorkId != null) {
      map['suggested_work_id'] = Variable<int>(suggestedWorkId);
    }
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    map['manual'] = Variable<bool>(manual);
    return map;
  }

  VideosCompanion toCompanion(bool nullToAbsent) {
    return VideosCompanion(
      id: Value(id),
      channelId: Value(channelId),
      title: Value(title),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      thumbnailUrl: thumbnailUrl == null && nullToAbsent ? const Value.absent() : Value(thumbnailUrl),
      publishedAt: publishedAt == null && nullToAbsent ? const Value.absent() : Value(publishedAt),
      durationSec: durationSec == null && nullToAbsent ? const Value.absent() : Value(durationSec),
      viewCount: viewCount == null && nullToAbsent ? const Value.absent() : Value(viewCount),
      embeddable: Value(embeddable),
      removed: Value(removed),
      fetchedAt: Value(fetchedAt),
      type: Value(type),
      language: Value(language),
      parsedTitle: parsedTitle == null && nullToAbsent ? const Value.absent() : Value(parsedTitle),
      chapterFrom: chapterFrom == null && nullToAbsent ? const Value.absent() : Value(chapterFrom),
      chapterTo: chapterTo == null && nullToAbsent ? const Value.absent() : Value(chapterTo),
      season: season == null && nullToAbsent ? const Value.absent() : Value(season),
      part: part == null && nullToAbsent ? const Value.absent() : Value(part),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
      suggestedWorkId: suggestedWorkId == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedWorkId),
      confidence: confidence == null && nullToAbsent ? const Value.absent() : Value(confidence),
      manual: Value(manual),
    );
  }

  factory Video.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Video(
      id: serializer.fromJson<String>(json['id']),
      channelId: serializer.fromJson<String>(json['channelId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      thumbnailUrl: serializer.fromJson<String?>(json['thumbnailUrl']),
      publishedAt: serializer.fromJson<DateTime?>(json['publishedAt']),
      durationSec: serializer.fromJson<int?>(json['durationSec']),
      viewCount: serializer.fromJson<int?>(json['viewCount']),
      embeddable: serializer.fromJson<bool>(json['embeddable']),
      removed: serializer.fromJson<bool>(json['removed']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      type: serializer.fromJson<String>(json['type']),
      language: serializer.fromJson<String>(json['language']),
      parsedTitle: serializer.fromJson<String?>(json['parsedTitle']),
      chapterFrom: serializer.fromJson<double?>(json['chapterFrom']),
      chapterTo: serializer.fromJson<double?>(json['chapterTo']),
      season: serializer.fromJson<int?>(json['season']),
      part: serializer.fromJson<int?>(json['part']),
      workId: serializer.fromJson<int?>(json['workId']),
      suggestedWorkId: serializer.fromJson<int?>(json['suggestedWorkId']),
      confidence: serializer.fromJson<double?>(json['confidence']),
      manual: serializer.fromJson<bool>(json['manual']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'channelId': serializer.toJson<String>(channelId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'thumbnailUrl': serializer.toJson<String?>(thumbnailUrl),
      'publishedAt': serializer.toJson<DateTime?>(publishedAt),
      'durationSec': serializer.toJson<int?>(durationSec),
      'viewCount': serializer.toJson<int?>(viewCount),
      'embeddable': serializer.toJson<bool>(embeddable),
      'removed': serializer.toJson<bool>(removed),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'type': serializer.toJson<String>(type),
      'language': serializer.toJson<String>(language),
      'parsedTitle': serializer.toJson<String?>(parsedTitle),
      'chapterFrom': serializer.toJson<double?>(chapterFrom),
      'chapterTo': serializer.toJson<double?>(chapterTo),
      'season': serializer.toJson<int?>(season),
      'part': serializer.toJson<int?>(part),
      'workId': serializer.toJson<int?>(workId),
      'suggestedWorkId': serializer.toJson<int?>(suggestedWorkId),
      'confidence': serializer.toJson<double?>(confidence),
      'manual': serializer.toJson<bool>(manual),
    };
  }

  Video copyWith({
    String? id,
    String? channelId,
    String? title,
    Value<String?> description = const Value.absent(),
    Value<String?> thumbnailUrl = const Value.absent(),
    Value<DateTime?> publishedAt = const Value.absent(),
    Value<int?> durationSec = const Value.absent(),
    Value<int?> viewCount = const Value.absent(),
    bool? embeddable,
    bool? removed,
    DateTime? fetchedAt,
    String? type,
    String? language,
    Value<String?> parsedTitle = const Value.absent(),
    Value<double?> chapterFrom = const Value.absent(),
    Value<double?> chapterTo = const Value.absent(),
    Value<int?> season = const Value.absent(),
    Value<int?> part = const Value.absent(),
    Value<int?> workId = const Value.absent(),
    Value<int?> suggestedWorkId = const Value.absent(),
    Value<double?> confidence = const Value.absent(),
    bool? manual,
  }) => Video(
    id: id ?? this.id,
    channelId: channelId ?? this.channelId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    thumbnailUrl: thumbnailUrl.present ? thumbnailUrl.value : this.thumbnailUrl,
    publishedAt: publishedAt.present ? publishedAt.value : this.publishedAt,
    durationSec: durationSec.present ? durationSec.value : this.durationSec,
    viewCount: viewCount.present ? viewCount.value : this.viewCount,
    embeddable: embeddable ?? this.embeddable,
    removed: removed ?? this.removed,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    type: type ?? this.type,
    language: language ?? this.language,
    parsedTitle: parsedTitle.present ? parsedTitle.value : this.parsedTitle,
    chapterFrom: chapterFrom.present ? chapterFrom.value : this.chapterFrom,
    chapterTo: chapterTo.present ? chapterTo.value : this.chapterTo,
    season: season.present ? season.value : this.season,
    part: part.present ? part.value : this.part,
    workId: workId.present ? workId.value : this.workId,
    suggestedWorkId: suggestedWorkId.present ? suggestedWorkId.value : this.suggestedWorkId,
    confidence: confidence.present ? confidence.value : this.confidence,
    manual: manual ?? this.manual,
  );
  Video copyWithCompanion(VideosCompanion data) {
    return Video(
      id: data.id.present ? data.id.value : this.id,
      channelId: data.channelId.present ? data.channelId.value : this.channelId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present ? data.description.value : this.description,
      thumbnailUrl: data.thumbnailUrl.present ? data.thumbnailUrl.value : this.thumbnailUrl,
      publishedAt: data.publishedAt.present ? data.publishedAt.value : this.publishedAt,
      durationSec: data.durationSec.present ? data.durationSec.value : this.durationSec,
      viewCount: data.viewCount.present ? data.viewCount.value : this.viewCount,
      embeddable: data.embeddable.present ? data.embeddable.value : this.embeddable,
      removed: data.removed.present ? data.removed.value : this.removed,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      type: data.type.present ? data.type.value : this.type,
      language: data.language.present ? data.language.value : this.language,
      parsedTitle: data.parsedTitle.present ? data.parsedTitle.value : this.parsedTitle,
      chapterFrom: data.chapterFrom.present ? data.chapterFrom.value : this.chapterFrom,
      chapterTo: data.chapterTo.present ? data.chapterTo.value : this.chapterTo,
      season: data.season.present ? data.season.value : this.season,
      part: data.part.present ? data.part.value : this.part,
      workId: data.workId.present ? data.workId.value : this.workId,
      suggestedWorkId: data.suggestedWorkId.present ? data.suggestedWorkId.value : this.suggestedWorkId,
      confidence: data.confidence.present ? data.confidence.value : this.confidence,
      manual: data.manual.present ? data.manual.value : this.manual,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Video(')
          ..write('id: $id, ')
          ..write('channelId: $channelId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('durationSec: $durationSec, ')
          ..write('viewCount: $viewCount, ')
          ..write('embeddable: $embeddable, ')
          ..write('removed: $removed, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('type: $type, ')
          ..write('language: $language, ')
          ..write('parsedTitle: $parsedTitle, ')
          ..write('chapterFrom: $chapterFrom, ')
          ..write('chapterTo: $chapterTo, ')
          ..write('season: $season, ')
          ..write('part: $part, ')
          ..write('workId: $workId, ')
          ..write('suggestedWorkId: $suggestedWorkId, ')
          ..write('confidence: $confidence, ')
          ..write('manual: $manual')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    channelId,
    title,
    description,
    thumbnailUrl,
    publishedAt,
    durationSec,
    viewCount,
    embeddable,
    removed,
    fetchedAt,
    type,
    language,
    parsedTitle,
    chapterFrom,
    chapterTo,
    season,
    part,
    workId,
    suggestedWorkId,
    confidence,
    manual,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Video &&
          other.id == this.id &&
          other.channelId == this.channelId &&
          other.title == this.title &&
          other.description == this.description &&
          other.thumbnailUrl == this.thumbnailUrl &&
          other.publishedAt == this.publishedAt &&
          other.durationSec == this.durationSec &&
          other.viewCount == this.viewCount &&
          other.embeddable == this.embeddable &&
          other.removed == this.removed &&
          other.fetchedAt == this.fetchedAt &&
          other.type == this.type &&
          other.language == this.language &&
          other.parsedTitle == this.parsedTitle &&
          other.chapterFrom == this.chapterFrom &&
          other.chapterTo == this.chapterTo &&
          other.season == this.season &&
          other.part == this.part &&
          other.workId == this.workId &&
          other.suggestedWorkId == this.suggestedWorkId &&
          other.confidence == this.confidence &&
          other.manual == this.manual);
}

class VideosCompanion extends UpdateCompanion<Video> {
  final Value<String> id;
  final Value<String> channelId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String?> thumbnailUrl;
  final Value<DateTime?> publishedAt;
  final Value<int?> durationSec;
  final Value<int?> viewCount;
  final Value<bool> embeddable;
  final Value<bool> removed;
  final Value<DateTime> fetchedAt;
  final Value<String> type;
  final Value<String> language;
  final Value<String?> parsedTitle;
  final Value<double?> chapterFrom;
  final Value<double?> chapterTo;
  final Value<int?> season;
  final Value<int?> part;
  final Value<int?> workId;
  final Value<int?> suggestedWorkId;
  final Value<double?> confidence;
  final Value<bool> manual;
  final Value<int> rowid;
  const VideosCompanion({
    this.id = const Value.absent(),
    this.channelId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.thumbnailUrl = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.viewCount = const Value.absent(),
    this.embeddable = const Value.absent(),
    this.removed = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.type = const Value.absent(),
    this.language = const Value.absent(),
    this.parsedTitle = const Value.absent(),
    this.chapterFrom = const Value.absent(),
    this.chapterTo = const Value.absent(),
    this.season = const Value.absent(),
    this.part = const Value.absent(),
    this.workId = const Value.absent(),
    this.suggestedWorkId = const Value.absent(),
    this.confidence = const Value.absent(),
    this.manual = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VideosCompanion.insert({
    required String id,
    required String channelId,
    required String title,
    this.description = const Value.absent(),
    this.thumbnailUrl = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.viewCount = const Value.absent(),
    this.embeddable = const Value.absent(),
    this.removed = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.type = const Value.absent(),
    this.language = const Value.absent(),
    this.parsedTitle = const Value.absent(),
    this.chapterFrom = const Value.absent(),
    this.chapterTo = const Value.absent(),
    this.season = const Value.absent(),
    this.part = const Value.absent(),
    this.workId = const Value.absent(),
    this.suggestedWorkId = const Value.absent(),
    this.confidence = const Value.absent(),
    this.manual = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       channelId = Value(channelId),
       title = Value(title);
  static Insertable<Video> custom({
    Expression<String>? id,
    Expression<String>? channelId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? thumbnailUrl,
    Expression<DateTime>? publishedAt,
    Expression<int>? durationSec,
    Expression<int>? viewCount,
    Expression<bool>? embeddable,
    Expression<bool>? removed,
    Expression<DateTime>? fetchedAt,
    Expression<String>? type,
    Expression<String>? language,
    Expression<String>? parsedTitle,
    Expression<double>? chapterFrom,
    Expression<double>? chapterTo,
    Expression<int>? season,
    Expression<int>? part,
    Expression<int>? workId,
    Expression<int>? suggestedWorkId,
    Expression<double>? confidence,
    Expression<bool>? manual,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (channelId != null) 'channel_id': channelId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (publishedAt != null) 'published_at': publishedAt,
      if (durationSec != null) 'duration_sec': durationSec,
      if (viewCount != null) 'view_count': viewCount,
      if (embeddable != null) 'embeddable': embeddable,
      if (removed != null) 'removed': removed,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (type != null) 'type': type,
      if (language != null) 'language': language,
      if (parsedTitle != null) 'parsed_title': parsedTitle,
      if (chapterFrom != null) 'chapter_from': chapterFrom,
      if (chapterTo != null) 'chapter_to': chapterTo,
      if (season != null) 'season': season,
      if (part != null) 'part': part,
      if (workId != null) 'work_id': workId,
      if (suggestedWorkId != null) 'suggested_work_id': suggestedWorkId,
      if (confidence != null) 'confidence': confidence,
      if (manual != null) 'manual': manual,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VideosCompanion copyWith({
    Value<String>? id,
    Value<String>? channelId,
    Value<String>? title,
    Value<String?>? description,
    Value<String?>? thumbnailUrl,
    Value<DateTime?>? publishedAt,
    Value<int?>? durationSec,
    Value<int?>? viewCount,
    Value<bool>? embeddable,
    Value<bool>? removed,
    Value<DateTime>? fetchedAt,
    Value<String>? type,
    Value<String>? language,
    Value<String?>? parsedTitle,
    Value<double?>? chapterFrom,
    Value<double?>? chapterTo,
    Value<int?>? season,
    Value<int?>? part,
    Value<int?>? workId,
    Value<int?>? suggestedWorkId,
    Value<double?>? confidence,
    Value<bool>? manual,
    Value<int>? rowid,
  }) {
    return VideosCompanion(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      durationSec: durationSec ?? this.durationSec,
      viewCount: viewCount ?? this.viewCount,
      embeddable: embeddable ?? this.embeddable,
      removed: removed ?? this.removed,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      type: type ?? this.type,
      language: language ?? this.language,
      parsedTitle: parsedTitle ?? this.parsedTitle,
      chapterFrom: chapterFrom ?? this.chapterFrom,
      chapterTo: chapterTo ?? this.chapterTo,
      season: season ?? this.season,
      part: part ?? this.part,
      workId: workId ?? this.workId,
      suggestedWorkId: suggestedWorkId ?? this.suggestedWorkId,
      confidence: confidence ?? this.confidence,
      manual: manual ?? this.manual,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (channelId.present) {
      map['channel_id'] = Variable<String>(channelId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (thumbnailUrl.present) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<int>(durationSec.value);
    }
    if (viewCount.present) {
      map['view_count'] = Variable<int>(viewCount.value);
    }
    if (embeddable.present) {
      map['embeddable'] = Variable<bool>(embeddable.value);
    }
    if (removed.present) {
      map['removed'] = Variable<bool>(removed.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (parsedTitle.present) {
      map['parsed_title'] = Variable<String>(parsedTitle.value);
    }
    if (chapterFrom.present) {
      map['chapter_from'] = Variable<double>(chapterFrom.value);
    }
    if (chapterTo.present) {
      map['chapter_to'] = Variable<double>(chapterTo.value);
    }
    if (season.present) {
      map['season'] = Variable<int>(season.value);
    }
    if (part.present) {
      map['part'] = Variable<int>(part.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (suggestedWorkId.present) {
      map['suggested_work_id'] = Variable<int>(suggestedWorkId.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (manual.present) {
      map['manual'] = Variable<bool>(manual.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VideosCompanion(')
          ..write('id: $id, ')
          ..write('channelId: $channelId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('durationSec: $durationSec, ')
          ..write('viewCount: $viewCount, ')
          ..write('embeddable: $embeddable, ')
          ..write('removed: $removed, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('type: $type, ')
          ..write('language: $language, ')
          ..write('parsedTitle: $parsedTitle, ')
          ..write('chapterFrom: $chapterFrom, ')
          ..write('chapterTo: $chapterTo, ')
          ..write('season: $season, ')
          ..write('part: $part, ')
          ..write('workId: $workId, ')
          ..write('suggestedWorkId: $suggestedWorkId, ')
          ..write('confidence: $confidence, ')
          ..write('manual: $manual, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MatchCorrectionsTable extends MatchCorrections
    with TableInfo<$MatchCorrectionsTable, MatchCorrection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MatchCorrectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _normMeta = const VerificationMeta('norm');
  @override
  late final GeneratedColumn<String> norm = GeneratedColumn<String>(
    'norm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  @override
  List<GeneratedColumn> get $columns => [norm, workId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'match_corrections';
  @override
  VerificationContext validateIntegrity(Insertable<MatchCorrection> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('norm')) {
      context.handle(_normMeta, norm.isAcceptableOrUnknown(data['norm']!, _normMeta));
    } else if (isInserting) {
      context.missing(_normMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {norm};
  @override
  MatchCorrection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MatchCorrection(
      norm: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}norm'])!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
    );
  }

  @override
  $MatchCorrectionsTable createAlias(String alias) {
    return $MatchCorrectionsTable(attachedDatabase, alias);
  }
}

class MatchCorrection extends DataClass implements Insertable<MatchCorrection> {
  final String norm;
  final int? workId;
  const MatchCorrection({required this.norm, this.workId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['norm'] = Variable<String>(norm);
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    return map;
  }

  MatchCorrectionsCompanion toCompanion(bool nullToAbsent) {
    return MatchCorrectionsCompanion(
      norm: Value(norm),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
    );
  }

  factory MatchCorrection.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MatchCorrection(
      norm: serializer.fromJson<String>(json['norm']),
      workId: serializer.fromJson<int?>(json['workId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'norm': serializer.toJson<String>(norm),
      'workId': serializer.toJson<int?>(workId),
    };
  }

  MatchCorrection copyWith({String? norm, Value<int?> workId = const Value.absent()}) =>
      MatchCorrection(norm: norm ?? this.norm, workId: workId.present ? workId.value : this.workId);
  MatchCorrection copyWithCompanion(MatchCorrectionsCompanion data) {
    return MatchCorrection(
      norm: data.norm.present ? data.norm.value : this.norm,
      workId: data.workId.present ? data.workId.value : this.workId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MatchCorrection(')
          ..write('norm: $norm, ')
          ..write('workId: $workId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(norm, workId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MatchCorrection && other.norm == this.norm && other.workId == this.workId);
}

class MatchCorrectionsCompanion extends UpdateCompanion<MatchCorrection> {
  final Value<String> norm;
  final Value<int?> workId;
  final Value<int> rowid;
  const MatchCorrectionsCompanion({
    this.norm = const Value.absent(),
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MatchCorrectionsCompanion.insert({
    required String norm,
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : norm = Value(norm);
  static Insertable<MatchCorrection> custom({
    Expression<String>? norm,
    Expression<int>? workId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (norm != null) 'norm': norm,
      if (workId != null) 'work_id': workId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MatchCorrectionsCompanion copyWith({Value<String>? norm, Value<int?>? workId, Value<int>? rowid}) {
    return MatchCorrectionsCompanion(
      norm: norm ?? this.norm,
      workId: workId ?? this.workId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (norm.present) {
      map['norm'] = Variable<String>(norm.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MatchCorrectionsCompanion(')
          ..write('norm: $norm, ')
          ..write('workId: $workId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibraryEntriesTable extends LibraryEntries with TableInfo<$LibraryEntriesTable, LibraryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('planned'),
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta('favorite');
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("favorite" IN (0, 1))'),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesSpoilerMeta = const VerificationMeta('notesSpoiler');
  @override
  late final GeneratedColumn<bool> notesSpoiler = GeneratedColumn<bool>(
    'notes_spoiler',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("notes_spoiler" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _chapterReadMeta = const VerificationMeta('chapterRead');
  @override
  late final GeneratedColumn<double> chapterRead = GeneratedColumn<double>(
    'chapter_read',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chapterWatchedMeta = const VerificationMeta('chapterWatched');
  @override
  late final GeneratedColumn<double> chapterWatched = GeneratedColumn<double>(
    'chapter_watched',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preferredChannelIdMeta = const VerificationMeta('preferredChannelId');
  @override
  late final GeneratedColumn<String> preferredChannelId = GeneratedColumn<String>(
    'preferred_channel_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    workId,
    status,
    favorite,
    rating,
    notes,
    notesSpoiler,
    chapterRead,
    chapterWatched,
    preferredChannelId,
    addedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_entries';
  @override
  VerificationContext validateIntegrity(Insertable<LibraryEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('favorite')) {
      context.handle(_favoriteMeta, favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta));
    }
    if (data.containsKey('rating')) {
      context.handle(_ratingMeta, rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('notes_spoiler')) {
      context.handle(
        _notesSpoilerMeta,
        notesSpoiler.isAcceptableOrUnknown(data['notes_spoiler']!, _notesSpoilerMeta),
      );
    }
    if (data.containsKey('chapter_read')) {
      context.handle(
        _chapterReadMeta,
        chapterRead.isAcceptableOrUnknown(data['chapter_read']!, _chapterReadMeta),
      );
    }
    if (data.containsKey('chapter_watched')) {
      context.handle(
        _chapterWatchedMeta,
        chapterWatched.isAcceptableOrUnknown(data['chapter_watched']!, _chapterWatchedMeta),
      );
    }
    if (data.containsKey('preferred_channel_id')) {
      context.handle(
        _preferredChannelIdMeta,
        preferredChannelId.isAcceptableOrUnknown(data['preferred_channel_id']!, _preferredChannelIdMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {workId};
  @override
  LibraryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryEntry(
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      favorite: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}favorite'])!,
      rating: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rating']),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes']),
      notesSpoiler: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notes_spoiler'],
      )!,
      chapterRead: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}chapter_read'],
      ),
      chapterWatched: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}chapter_watched'],
      ),
      preferredChannelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preferred_channel_id'],
      ),
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LibraryEntriesTable createAlias(String alias) {
    return $LibraryEntriesTable(attachedDatabase, alias);
  }
}

class LibraryEntry extends DataClass implements Insertable<LibraryEntry> {
  final int workId;

  /// watching, reading, planned, watched, read, paused, dropped.
  final String status;
  final bool favorite;
  final int? rating;
  final String? notes;
  final bool notesSpoiler;
  final double? chapterRead;
  final double? chapterWatched;
  final String? preferredChannelId;
  final DateTime addedAt;
  final DateTime updatedAt;
  const LibraryEntry({
    required this.workId,
    required this.status,
    required this.favorite,
    this.rating,
    this.notes,
    required this.notesSpoiler,
    this.chapterRead,
    this.chapterWatched,
    this.preferredChannelId,
    required this.addedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['work_id'] = Variable<int>(workId);
    map['status'] = Variable<String>(status);
    map['favorite'] = Variable<bool>(favorite);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['notes_spoiler'] = Variable<bool>(notesSpoiler);
    if (!nullToAbsent || chapterRead != null) {
      map['chapter_read'] = Variable<double>(chapterRead);
    }
    if (!nullToAbsent || chapterWatched != null) {
      map['chapter_watched'] = Variable<double>(chapterWatched);
    }
    if (!nullToAbsent || preferredChannelId != null) {
      map['preferred_channel_id'] = Variable<String>(preferredChannelId);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LibraryEntriesCompanion toCompanion(bool nullToAbsent) {
    return LibraryEntriesCompanion(
      workId: Value(workId),
      status: Value(status),
      favorite: Value(favorite),
      rating: rating == null && nullToAbsent ? const Value.absent() : Value(rating),
      notes: notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      notesSpoiler: Value(notesSpoiler),
      chapterRead: chapterRead == null && nullToAbsent ? const Value.absent() : Value(chapterRead),
      chapterWatched: chapterWatched == null && nullToAbsent ? const Value.absent() : Value(chapterWatched),
      preferredChannelId: preferredChannelId == null && nullToAbsent
          ? const Value.absent()
          : Value(preferredChannelId),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LibraryEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryEntry(
      workId: serializer.fromJson<int>(json['workId']),
      status: serializer.fromJson<String>(json['status']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      rating: serializer.fromJson<int?>(json['rating']),
      notes: serializer.fromJson<String?>(json['notes']),
      notesSpoiler: serializer.fromJson<bool>(json['notesSpoiler']),
      chapterRead: serializer.fromJson<double?>(json['chapterRead']),
      chapterWatched: serializer.fromJson<double?>(json['chapterWatched']),
      preferredChannelId: serializer.fromJson<String?>(json['preferredChannelId']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'workId': serializer.toJson<int>(workId),
      'status': serializer.toJson<String>(status),
      'favorite': serializer.toJson<bool>(favorite),
      'rating': serializer.toJson<int?>(rating),
      'notes': serializer.toJson<String?>(notes),
      'notesSpoiler': serializer.toJson<bool>(notesSpoiler),
      'chapterRead': serializer.toJson<double?>(chapterRead),
      'chapterWatched': serializer.toJson<double?>(chapterWatched),
      'preferredChannelId': serializer.toJson<String?>(preferredChannelId),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LibraryEntry copyWith({
    int? workId,
    String? status,
    bool? favorite,
    Value<int?> rating = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    bool? notesSpoiler,
    Value<double?> chapterRead = const Value.absent(),
    Value<double?> chapterWatched = const Value.absent(),
    Value<String?> preferredChannelId = const Value.absent(),
    DateTime? addedAt,
    DateTime? updatedAt,
  }) => LibraryEntry(
    workId: workId ?? this.workId,
    status: status ?? this.status,
    favorite: favorite ?? this.favorite,
    rating: rating.present ? rating.value : this.rating,
    notes: notes.present ? notes.value : this.notes,
    notesSpoiler: notesSpoiler ?? this.notesSpoiler,
    chapterRead: chapterRead.present ? chapterRead.value : this.chapterRead,
    chapterWatched: chapterWatched.present ? chapterWatched.value : this.chapterWatched,
    preferredChannelId: preferredChannelId.present ? preferredChannelId.value : this.preferredChannelId,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LibraryEntry copyWithCompanion(LibraryEntriesCompanion data) {
    return LibraryEntry(
      workId: data.workId.present ? data.workId.value : this.workId,
      status: data.status.present ? data.status.value : this.status,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      rating: data.rating.present ? data.rating.value : this.rating,
      notes: data.notes.present ? data.notes.value : this.notes,
      notesSpoiler: data.notesSpoiler.present ? data.notesSpoiler.value : this.notesSpoiler,
      chapterRead: data.chapterRead.present ? data.chapterRead.value : this.chapterRead,
      chapterWatched: data.chapterWatched.present ? data.chapterWatched.value : this.chapterWatched,
      preferredChannelId: data.preferredChannelId.present
          ? data.preferredChannelId.value
          : this.preferredChannelId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryEntry(')
          ..write('workId: $workId, ')
          ..write('status: $status, ')
          ..write('favorite: $favorite, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('notesSpoiler: $notesSpoiler, ')
          ..write('chapterRead: $chapterRead, ')
          ..write('chapterWatched: $chapterWatched, ')
          ..write('preferredChannelId: $preferredChannelId, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    workId,
    status,
    favorite,
    rating,
    notes,
    notesSpoiler,
    chapterRead,
    chapterWatched,
    preferredChannelId,
    addedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryEntry &&
          other.workId == this.workId &&
          other.status == this.status &&
          other.favorite == this.favorite &&
          other.rating == this.rating &&
          other.notes == this.notes &&
          other.notesSpoiler == this.notesSpoiler &&
          other.chapterRead == this.chapterRead &&
          other.chapterWatched == this.chapterWatched &&
          other.preferredChannelId == this.preferredChannelId &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt);
}

class LibraryEntriesCompanion extends UpdateCompanion<LibraryEntry> {
  final Value<int> workId;
  final Value<String> status;
  final Value<bool> favorite;
  final Value<int?> rating;
  final Value<String?> notes;
  final Value<bool> notesSpoiler;
  final Value<double?> chapterRead;
  final Value<double?> chapterWatched;
  final Value<String?> preferredChannelId;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  const LibraryEntriesCompanion({
    this.workId = const Value.absent(),
    this.status = const Value.absent(),
    this.favorite = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.notesSpoiler = const Value.absent(),
    this.chapterRead = const Value.absent(),
    this.chapterWatched = const Value.absent(),
    this.preferredChannelId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  LibraryEntriesCompanion.insert({
    this.workId = const Value.absent(),
    this.status = const Value.absent(),
    this.favorite = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.notesSpoiler = const Value.absent(),
    this.chapterRead = const Value.absent(),
    this.chapterWatched = const Value.absent(),
    this.preferredChannelId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<LibraryEntry> custom({
    Expression<int>? workId,
    Expression<String>? status,
    Expression<bool>? favorite,
    Expression<int>? rating,
    Expression<String>? notes,
    Expression<bool>? notesSpoiler,
    Expression<double>? chapterRead,
    Expression<double>? chapterWatched,
    Expression<String>? preferredChannelId,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (workId != null) 'work_id': workId,
      if (status != null) 'status': status,
      if (favorite != null) 'favorite': favorite,
      if (rating != null) 'rating': rating,
      if (notes != null) 'notes': notes,
      if (notesSpoiler != null) 'notes_spoiler': notesSpoiler,
      if (chapterRead != null) 'chapter_read': chapterRead,
      if (chapterWatched != null) 'chapter_watched': chapterWatched,
      if (preferredChannelId != null) 'preferred_channel_id': preferredChannelId,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  LibraryEntriesCompanion copyWith({
    Value<int>? workId,
    Value<String>? status,
    Value<bool>? favorite,
    Value<int?>? rating,
    Value<String?>? notes,
    Value<bool>? notesSpoiler,
    Value<double?>? chapterRead,
    Value<double?>? chapterWatched,
    Value<String?>? preferredChannelId,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
  }) {
    return LibraryEntriesCompanion(
      workId: workId ?? this.workId,
      status: status ?? this.status,
      favorite: favorite ?? this.favorite,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      notesSpoiler: notesSpoiler ?? this.notesSpoiler,
      chapterRead: chapterRead ?? this.chapterRead,
      chapterWatched: chapterWatched ?? this.chapterWatched,
      preferredChannelId: preferredChannelId ?? this.preferredChannelId,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (notesSpoiler.present) {
      map['notes_spoiler'] = Variable<bool>(notesSpoiler.value);
    }
    if (chapterRead.present) {
      map['chapter_read'] = Variable<double>(chapterRead.value);
    }
    if (chapterWatched.present) {
      map['chapter_watched'] = Variable<double>(chapterWatched.value);
    }
    if (preferredChannelId.present) {
      map['preferred_channel_id'] = Variable<String>(preferredChannelId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryEntriesCompanion(')
          ..write('workId: $workId, ')
          ..write('status: $status, ')
          ..write('favorite: $favorite, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('notesSpoiler: $notesSpoiler, ')
          ..write('chapterRead: $chapterRead, ')
          ..write('chapterWatched: $chapterWatched, ')
          ..write('preferredChannelId: $preferredChannelId, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AnimeEntriesTable extends AnimeEntries with TableInfo<$AnimeEntriesTable, AnimeEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnimeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _animeIdMeta = const VerificationMeta('animeId');
  @override
  late final GeneratedColumn<String> animeId = GeneratedColumn<String>(
    'anime_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _titleEnMeta = const VerificationMeta('titleEn');
  @override
  late final GeneratedColumn<String> titleEn = GeneratedColumn<String>(
    'title_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta('coverUrl');
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('planned'),
  );
  static const VerificationMeta _episodeMeta = const VerificationMeta('episode');
  @override
  late final GeneratedColumn<int> episode = GeneratedColumn<int>(
    'episode',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _airedMeta = const VerificationMeta('aired');
  @override
  late final GeneratedColumn<int> aired = GeneratedColumn<int>(
    'aired',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta('checkedAt');
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    animeId,
    title,
    titleEn,
    coverUrl,
    status,
    episode,
    total,
    aired,
    checkedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'anime_entries';
  @override
  VerificationContext validateIntegrity(Insertable<AnimeEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('anime_id')) {
      context.handle(_animeIdMeta, animeId.isAcceptableOrUnknown(data['anime_id']!, _animeIdMeta));
    } else if (isInserting) {
      context.missing(_animeIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_en')) {
      context.handle(_titleEnMeta, titleEn.isAcceptableOrUnknown(data['title_en']!, _titleEnMeta));
    }
    if (data.containsKey('cover_url')) {
      context.handle(_coverUrlMeta, coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('episode')) {
      context.handle(_episodeMeta, episode.isAcceptableOrUnknown(data['episode']!, _episodeMeta));
    }
    if (data.containsKey('total')) {
      context.handle(_totalMeta, total.isAcceptableOrUnknown(data['total']!, _totalMeta));
    }
    if (data.containsKey('aired')) {
      context.handle(_airedMeta, aired.isAcceptableOrUnknown(data['aired']!, _airedMeta));
    }
    if (data.containsKey('checked_at')) {
      context.handle(_checkedAtMeta, checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {animeId};
  @override
  AnimeEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnimeEntry(
      animeId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}anime_id'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      titleEn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title_en']),
      coverUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cover_url']),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      episode: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}episode'])!,
      total: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}total']),
      aired: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}aired']),
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AnimeEntriesTable createAlias(String alias) {
    return $AnimeEntriesTable(attachedDatabase, alias);
  }
}

class AnimeEntry extends DataClass implements Insertable<AnimeEntry> {
  final String animeId;
  final String title;
  final String? titleEn;
  final String? coverUrl;

  /// watching, planned, watched, paused, dropped.
  final String status;

  /// Последняя просмотренная серия.
  final int episode;
  final int? total;

  /// Сколько серий вышло при последней проверке: по нему видно новые.
  final int? aired;
  final DateTime checkedAt;
  final DateTime updatedAt;
  const AnimeEntry({
    required this.animeId,
    required this.title,
    this.titleEn,
    this.coverUrl,
    required this.status,
    required this.episode,
    this.total,
    this.aired,
    required this.checkedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['anime_id'] = Variable<String>(animeId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleEn != null) {
      map['title_en'] = Variable<String>(titleEn);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    map['status'] = Variable<String>(status);
    map['episode'] = Variable<int>(episode);
    if (!nullToAbsent || total != null) {
      map['total'] = Variable<int>(total);
    }
    if (!nullToAbsent || aired != null) {
      map['aired'] = Variable<int>(aired);
    }
    map['checked_at'] = Variable<DateTime>(checkedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AnimeEntriesCompanion toCompanion(bool nullToAbsent) {
    return AnimeEntriesCompanion(
      animeId: Value(animeId),
      title: Value(title),
      titleEn: titleEn == null && nullToAbsent ? const Value.absent() : Value(titleEn),
      coverUrl: coverUrl == null && nullToAbsent ? const Value.absent() : Value(coverUrl),
      status: Value(status),
      episode: Value(episode),
      total: total == null && nullToAbsent ? const Value.absent() : Value(total),
      aired: aired == null && nullToAbsent ? const Value.absent() : Value(aired),
      checkedAt: Value(checkedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AnimeEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnimeEntry(
      animeId: serializer.fromJson<String>(json['animeId']),
      title: serializer.fromJson<String>(json['title']),
      titleEn: serializer.fromJson<String?>(json['titleEn']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      status: serializer.fromJson<String>(json['status']),
      episode: serializer.fromJson<int>(json['episode']),
      total: serializer.fromJson<int?>(json['total']),
      aired: serializer.fromJson<int?>(json['aired']),
      checkedAt: serializer.fromJson<DateTime>(json['checkedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'animeId': serializer.toJson<String>(animeId),
      'title': serializer.toJson<String>(title),
      'titleEn': serializer.toJson<String?>(titleEn),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'status': serializer.toJson<String>(status),
      'episode': serializer.toJson<int>(episode),
      'total': serializer.toJson<int?>(total),
      'aired': serializer.toJson<int?>(aired),
      'checkedAt': serializer.toJson<DateTime>(checkedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AnimeEntry copyWith({
    String? animeId,
    String? title,
    Value<String?> titleEn = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
    String? status,
    int? episode,
    Value<int?> total = const Value.absent(),
    Value<int?> aired = const Value.absent(),
    DateTime? checkedAt,
    DateTime? updatedAt,
  }) => AnimeEntry(
    animeId: animeId ?? this.animeId,
    title: title ?? this.title,
    titleEn: titleEn.present ? titleEn.value : this.titleEn,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    status: status ?? this.status,
    episode: episode ?? this.episode,
    total: total.present ? total.value : this.total,
    aired: aired.present ? aired.value : this.aired,
    checkedAt: checkedAt ?? this.checkedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AnimeEntry copyWithCompanion(AnimeEntriesCompanion data) {
    return AnimeEntry(
      animeId: data.animeId.present ? data.animeId.value : this.animeId,
      title: data.title.present ? data.title.value : this.title,
      titleEn: data.titleEn.present ? data.titleEn.value : this.titleEn,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      status: data.status.present ? data.status.value : this.status,
      episode: data.episode.present ? data.episode.value : this.episode,
      total: data.total.present ? data.total.value : this.total,
      aired: data.aired.present ? data.aired.value : this.aired,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnimeEntry(')
          ..write('animeId: $animeId, ')
          ..write('title: $title, ')
          ..write('titleEn: $titleEn, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('status: $status, ')
          ..write('episode: $episode, ')
          ..write('total: $total, ')
          ..write('aired: $aired, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(animeId, title, titleEn, coverUrl, status, episode, total, aired, checkedAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnimeEntry &&
          other.animeId == this.animeId &&
          other.title == this.title &&
          other.titleEn == this.titleEn &&
          other.coverUrl == this.coverUrl &&
          other.status == this.status &&
          other.episode == this.episode &&
          other.total == this.total &&
          other.aired == this.aired &&
          other.checkedAt == this.checkedAt &&
          other.updatedAt == this.updatedAt);
}

class AnimeEntriesCompanion extends UpdateCompanion<AnimeEntry> {
  final Value<String> animeId;
  final Value<String> title;
  final Value<String?> titleEn;
  final Value<String?> coverUrl;
  final Value<String> status;
  final Value<int> episode;
  final Value<int?> total;
  final Value<int?> aired;
  final Value<DateTime> checkedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AnimeEntriesCompanion({
    this.animeId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleEn = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.episode = const Value.absent(),
    this.total = const Value.absent(),
    this.aired = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnimeEntriesCompanion.insert({
    required String animeId,
    required String title,
    this.titleEn = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.episode = const Value.absent(),
    this.total = const Value.absent(),
    this.aired = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : animeId = Value(animeId),
       title = Value(title);
  static Insertable<AnimeEntry> custom({
    Expression<String>? animeId,
    Expression<String>? title,
    Expression<String>? titleEn,
    Expression<String>? coverUrl,
    Expression<String>? status,
    Expression<int>? episode,
    Expression<int>? total,
    Expression<int>? aired,
    Expression<DateTime>? checkedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (animeId != null) 'anime_id': animeId,
      if (title != null) 'title': title,
      if (titleEn != null) 'title_en': titleEn,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (status != null) 'status': status,
      if (episode != null) 'episode': episode,
      if (total != null) 'total': total,
      if (aired != null) 'aired': aired,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnimeEntriesCompanion copyWith({
    Value<String>? animeId,
    Value<String>? title,
    Value<String?>? titleEn,
    Value<String?>? coverUrl,
    Value<String>? status,
    Value<int>? episode,
    Value<int?>? total,
    Value<int?>? aired,
    Value<DateTime>? checkedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AnimeEntriesCompanion(
      animeId: animeId ?? this.animeId,
      title: title ?? this.title,
      titleEn: titleEn ?? this.titleEn,
      coverUrl: coverUrl ?? this.coverUrl,
      status: status ?? this.status,
      episode: episode ?? this.episode,
      total: total ?? this.total,
      aired: aired ?? this.aired,
      checkedAt: checkedAt ?? this.checkedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (animeId.present) {
      map['anime_id'] = Variable<String>(animeId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleEn.present) {
      map['title_en'] = Variable<String>(titleEn.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (episode.present) {
      map['episode'] = Variable<int>(episode.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (aired.present) {
      map['aired'] = Variable<int>(aired.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnimeEntriesCompanion(')
          ..write('animeId: $animeId, ')
          ..write('title: $title, ')
          ..write('titleEn: $titleEn, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('status: $status, ')
          ..write('episode: $episode, ')
          ..write('total: $total, ')
          ..write('aired: $aired, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionsTable extends Collections with TableInfo<$CollectionsTable, Collection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(Insertable<Collection> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Collection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Collection(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CollectionsTable createAlias(String alias) {
    return $CollectionsTable(attachedDatabase, alias);
  }
}

class Collection extends DataClass implements Insertable<Collection> {
  final int id;
  final String name;
  final DateTime createdAt;
  const Collection({required this.id, required this.name, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(id: Value(id), name: Value(name), createdAt: Value(createdAt));
  }

  factory Collection.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Collection(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Collection copyWith({int? id, String? name, DateTime? createdAt}) =>
      Collection(id: id ?? this.id, name: name ?? this.name, createdAt: createdAt ?? this.createdAt);
  Collection copyWithCompanion(CollectionsCompanion data) {
    return Collection(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Collection(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Collection &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class CollectionsCompanion extends UpdateCompanion<Collection> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  const CollectionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CollectionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Collection> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CollectionsCompanion copyWith({Value<int>? id, Value<String>? name, Value<DateTime>? createdAt}) {
    return CollectionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CollectionEntriesTable extends CollectionEntries
    with TableInfo<$CollectionEntriesTable, CollectionEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionIdMeta = const VerificationMeta('collectionId');
  @override
  late final GeneratedColumn<int> collectionId = GeneratedColumn<int>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES collections (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  @override
  List<GeneratedColumn> get $columns => [collectionId, workId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collection_entries';
  @override
  VerificationContext validateIntegrity(Insertable<CollectionEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(data['collection_id']!, _collectionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collectionId, workId};
  @override
  CollectionEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionEntry(
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collection_id'],
      )!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
    );
  }

  @override
  $CollectionEntriesTable createAlias(String alias) {
    return $CollectionEntriesTable(attachedDatabase, alias);
  }
}

class CollectionEntry extends DataClass implements Insertable<CollectionEntry> {
  final int collectionId;
  final int workId;
  const CollectionEntry({required this.collectionId, required this.workId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection_id'] = Variable<int>(collectionId);
    map['work_id'] = Variable<int>(workId);
    return map;
  }

  CollectionEntriesCompanion toCompanion(bool nullToAbsent) {
    return CollectionEntriesCompanion(collectionId: Value(collectionId), workId: Value(workId));
  }

  factory CollectionEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionEntry(
      collectionId: serializer.fromJson<int>(json['collectionId']),
      workId: serializer.fromJson<int>(json['workId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collectionId': serializer.toJson<int>(collectionId),
      'workId': serializer.toJson<int>(workId),
    };
  }

  CollectionEntry copyWith({int? collectionId, int? workId}) =>
      CollectionEntry(collectionId: collectionId ?? this.collectionId, workId: workId ?? this.workId);
  CollectionEntry copyWithCompanion(CollectionEntriesCompanion data) {
    return CollectionEntry(
      collectionId: data.collectionId.present ? data.collectionId.value : this.collectionId,
      workId: data.workId.present ? data.workId.value : this.workId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionEntry(')
          ..write('collectionId: $collectionId, ')
          ..write('workId: $workId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(collectionId, workId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionEntry && other.collectionId == this.collectionId && other.workId == this.workId);
}

class CollectionEntriesCompanion extends UpdateCompanion<CollectionEntry> {
  final Value<int> collectionId;
  final Value<int> workId;
  final Value<int> rowid;
  const CollectionEntriesCompanion({
    this.collectionId = const Value.absent(),
    this.workId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionEntriesCompanion.insert({
    required int collectionId,
    required int workId,
    this.rowid = const Value.absent(),
  }) : collectionId = Value(collectionId),
       workId = Value(workId);
  static Insertable<CollectionEntry> custom({
    Expression<int>? collectionId,
    Expression<int>? workId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collectionId != null) 'collection_id': collectionId,
      if (workId != null) 'work_id': workId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionEntriesCompanion copyWith({Value<int>? collectionId, Value<int>? workId, Value<int>? rowid}) {
    return CollectionEntriesCompanion(
      collectionId: collectionId ?? this.collectionId,
      workId: workId ?? this.workId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collectionId.present) {
      map['collection_id'] = Variable<int>(collectionId.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionEntriesCompanion(')
          ..write('collectionId: $collectionId, ')
          ..write('workId: $workId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackProgressTable extends PlaybackProgress
    with TableInfo<$PlaybackProgressTable, PlaybackProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta('mediaKey');
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionSecMeta = const VerificationMeta('positionSec');
  @override
  late final GeneratedColumn<int> positionSec = GeneratedColumn<int>(
    'position_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta('durationSec');
  @override
  late final GeneratedColumn<int> durationSec = GeneratedColumn<int>(
    'duration_sec',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedMeta = const VerificationMeta('finished');
  @override
  late final GeneratedColumn<bool> finished = GeneratedColumn<bool>(
    'finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("finished" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [mediaKey, positionSec, durationSec, finished, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaybackProgressData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_key')) {
      context.handle(_mediaKeyMeta, mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta));
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('position_sec')) {
      context.handle(
        _positionSecMeta,
        positionSec.isAcceptableOrUnknown(data['position_sec']!, _positionSecMeta),
      );
    } else if (isInserting) {
      context.missing(_positionSecMeta);
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(data['duration_sec']!, _durationSecMeta),
      );
    }
    if (data.containsKey('finished')) {
      context.handle(_finishedMeta, finished.isAcceptableOrUnknown(data['finished']!, _finishedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  PlaybackProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackProgressData(
      mediaKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}media_key'])!,
      positionSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_sec'],
      )!,
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_sec'],
      ),
      finished: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}finished'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PlaybackProgressTable createAlias(String alias) {
    return $PlaybackProgressTable(attachedDatabase, alias);
  }
}

class PlaybackProgressData extends DataClass implements Insertable<PlaybackProgressData> {
  final String mediaKey;
  final int positionSec;
  final int? durationSec;
  final bool finished;
  final DateTime updatedAt;
  const PlaybackProgressData({
    required this.mediaKey,
    required this.positionSec,
    this.durationSec,
    required this.finished,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['position_sec'] = Variable<int>(positionSec);
    if (!nullToAbsent || durationSec != null) {
      map['duration_sec'] = Variable<int>(durationSec);
    }
    map['finished'] = Variable<bool>(finished);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PlaybackProgressCompanion toCompanion(bool nullToAbsent) {
    return PlaybackProgressCompanion(
      mediaKey: Value(mediaKey),
      positionSec: Value(positionSec),
      durationSec: durationSec == null && nullToAbsent ? const Value.absent() : Value(durationSec),
      finished: Value(finished),
      updatedAt: Value(updatedAt),
    );
  }

  factory PlaybackProgressData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackProgressData(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      positionSec: serializer.fromJson<int>(json['positionSec']),
      durationSec: serializer.fromJson<int?>(json['durationSec']),
      finished: serializer.fromJson<bool>(json['finished']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'positionSec': serializer.toJson<int>(positionSec),
      'durationSec': serializer.toJson<int?>(durationSec),
      'finished': serializer.toJson<bool>(finished),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PlaybackProgressData copyWith({
    String? mediaKey,
    int? positionSec,
    Value<int?> durationSec = const Value.absent(),
    bool? finished,
    DateTime? updatedAt,
  }) => PlaybackProgressData(
    mediaKey: mediaKey ?? this.mediaKey,
    positionSec: positionSec ?? this.positionSec,
    durationSec: durationSec.present ? durationSec.value : this.durationSec,
    finished: finished ?? this.finished,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PlaybackProgressData copyWithCompanion(PlaybackProgressCompanion data) {
    return PlaybackProgressData(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      positionSec: data.positionSec.present ? data.positionSec.value : this.positionSec,
      durationSec: data.durationSec.present ? data.durationSec.value : this.durationSec,
      finished: data.finished.present ? data.finished.value : this.finished,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackProgressData(')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionSec: $positionSec, ')
          ..write('durationSec: $durationSec, ')
          ..write('finished: $finished, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(mediaKey, positionSec, durationSec, finished, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackProgressData &&
          other.mediaKey == this.mediaKey &&
          other.positionSec == this.positionSec &&
          other.durationSec == this.durationSec &&
          other.finished == this.finished &&
          other.updatedAt == this.updatedAt);
}

class PlaybackProgressCompanion extends UpdateCompanion<PlaybackProgressData> {
  final Value<String> mediaKey;
  final Value<int> positionSec;
  final Value<int?> durationSec;
  final Value<bool> finished;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PlaybackProgressCompanion({
    this.mediaKey = const Value.absent(),
    this.positionSec = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.finished = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaybackProgressCompanion.insert({
    required String mediaKey,
    required int positionSec,
    this.durationSec = const Value.absent(),
    this.finished = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       positionSec = Value(positionSec);
  static Insertable<PlaybackProgressData> custom({
    Expression<String>? mediaKey,
    Expression<int>? positionSec,
    Expression<int>? durationSec,
    Expression<bool>? finished,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (positionSec != null) 'position_sec': positionSec,
      if (durationSec != null) 'duration_sec': durationSec,
      if (finished != null) 'finished': finished,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaybackProgressCompanion copyWith({
    Value<String>? mediaKey,
    Value<int>? positionSec,
    Value<int?>? durationSec,
    Value<bool>? finished,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PlaybackProgressCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      positionSec: positionSec ?? this.positionSec,
      durationSec: durationSec ?? this.durationSec,
      finished: finished ?? this.finished,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (positionSec.present) {
      map['position_sec'] = Variable<int>(positionSec.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<int>(durationSec.value);
    }
    if (finished.present) {
      map['finished'] = Variable<bool>(finished.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackProgressCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionSec: $positionSec, ')
          ..write('durationSec: $durationSec, ')
          ..write('finished: $finished, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WatchHistoryTable extends WatchHistory with TableInfo<$WatchHistoryTable, WatchHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WatchHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta('mediaKey');
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _watchedAtMeta = const VerificationMeta('watchedAt');
  @override
  late final GeneratedColumn<DateTime> watchedAt = GeneratedColumn<DateTime>(
    'watched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta('seconds');
  @override
  late final GeneratedColumn<int> seconds = GeneratedColumn<int>(
    'seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, mediaKey, watchedAt, seconds];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'watch_history';
  @override
  VerificationContext validateIntegrity(Insertable<WatchHistoryData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(_mediaKeyMeta, mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta));
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('watched_at')) {
      context.handle(_watchedAtMeta, watchedAt.isAcceptableOrUnknown(data['watched_at']!, _watchedAtMeta));
    }
    if (data.containsKey('seconds')) {
      context.handle(_secondsMeta, seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WatchHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WatchHistoryData(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      mediaKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}media_key'])!,
      watchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}watched_at'],
      )!,
      seconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}seconds'])!,
    );
  }

  @override
  $WatchHistoryTable createAlias(String alias) {
    return $WatchHistoryTable(attachedDatabase, alias);
  }
}

class WatchHistoryData extends DataClass implements Insertable<WatchHistoryData> {
  final int id;
  final String mediaKey;
  final DateTime watchedAt;
  final int seconds;
  const WatchHistoryData({
    required this.id,
    required this.mediaKey,
    required this.watchedAt,
    required this.seconds,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['watched_at'] = Variable<DateTime>(watchedAt);
    map['seconds'] = Variable<int>(seconds);
    return map;
  }

  WatchHistoryCompanion toCompanion(bool nullToAbsent) {
    return WatchHistoryCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      watchedAt: Value(watchedAt),
      seconds: Value(seconds),
    );
  }

  factory WatchHistoryData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WatchHistoryData(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      watchedAt: serializer.fromJson<DateTime>(json['watchedAt']),
      seconds: serializer.fromJson<int>(json['seconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'watchedAt': serializer.toJson<DateTime>(watchedAt),
      'seconds': serializer.toJson<int>(seconds),
    };
  }

  WatchHistoryData copyWith({int? id, String? mediaKey, DateTime? watchedAt, int? seconds}) =>
      WatchHistoryData(
        id: id ?? this.id,
        mediaKey: mediaKey ?? this.mediaKey,
        watchedAt: watchedAt ?? this.watchedAt,
        seconds: seconds ?? this.seconds,
      );
  WatchHistoryData copyWithCompanion(WatchHistoryCompanion data) {
    return WatchHistoryData(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      watchedAt: data.watchedAt.present ? data.watchedAt.value : this.watchedAt,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WatchHistoryData(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('watchedAt: $watchedAt, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, mediaKey, watchedAt, seconds);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WatchHistoryData &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.watchedAt == this.watchedAt &&
          other.seconds == this.seconds);
}

class WatchHistoryCompanion extends UpdateCompanion<WatchHistoryData> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<DateTime> watchedAt;
  final Value<int> seconds;
  const WatchHistoryCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.watchedAt = const Value.absent(),
    this.seconds = const Value.absent(),
  });
  WatchHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    this.watchedAt = const Value.absent(),
    this.seconds = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<WatchHistoryData> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<DateTime>? watchedAt,
    Expression<int>? seconds,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (watchedAt != null) 'watched_at': watchedAt,
      if (seconds != null) 'seconds': seconds,
    });
  }

  WatchHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<DateTime>? watchedAt,
    Value<int>? seconds,
  }) {
    return WatchHistoryCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      watchedAt: watchedAt ?? this.watchedAt,
      seconds: seconds ?? this.seconds,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (watchedAt.present) {
      map['watched_at'] = Variable<DateTime>(watchedAt.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<int>(seconds.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WatchHistoryCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('watchedAt: $watchedAt, ')
          ..write('seconds: $seconds')
          ..write(')'))
        .toString();
  }
}

class $LocalMediaTable extends LocalMedia with TableInfo<$LocalMediaTable, LocalMediaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMediaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta('sizeBytes');
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta('chapter');
  @override
  late final GeneratedColumn<double> chapter = GeneratedColumn<double>(
    'chapter',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _downloadedMeta = const VerificationMeta('downloaded');
  @override
  late final GeneratedColumn<bool> downloaded = GeneratedColumn<bool>(
    'downloaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("downloaded" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    path,
    title,
    kind,
    sizeBytes,
    workId,
    chapter,
    downloaded,
    addedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_media';
  @override
  VerificationContext validateIntegrity(Insertable<LocalMediaData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(_sizeBytesMeta, sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    if (data.containsKey('chapter')) {
      context.handle(_chapterMeta, chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta));
    }
    if (data.containsKey('downloaded')) {
      context.handle(_downloadedMeta, downloaded.isAcceptableOrUnknown(data['downloaded']!, _downloadedMeta));
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMediaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMediaData(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      sizeBytes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size_bytes']),
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
      chapter: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}chapter']),
      downloaded: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}downloaded'])!,
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $LocalMediaTable createAlias(String alias) {
    return $LocalMediaTable(attachedDatabase, alias);
  }
}

class LocalMediaData extends DataClass implements Insertable<LocalMediaData> {
  final int id;
  final String path;
  final String title;
  final String kind;
  final int? sizeBytes;
  final int? workId;
  final double? chapter;

  /// Файл загружен приложением; только такие файлы приложение может удалять с диска.
  final bool downloaded;
  final DateTime addedAt;
  const LocalMediaData({
    required this.id,
    required this.path,
    required this.title,
    required this.kind,
    this.sizeBytes,
    this.workId,
    this.chapter,
    required this.downloaded,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path'] = Variable<String>(path);
    map['title'] = Variable<String>(title);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    if (!nullToAbsent || chapter != null) {
      map['chapter'] = Variable<double>(chapter);
    }
    map['downloaded'] = Variable<bool>(downloaded);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  LocalMediaCompanion toCompanion(bool nullToAbsent) {
    return LocalMediaCompanion(
      id: Value(id),
      path: Value(path),
      title: Value(title),
      kind: Value(kind),
      sizeBytes: sizeBytes == null && nullToAbsent ? const Value.absent() : Value(sizeBytes),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
      chapter: chapter == null && nullToAbsent ? const Value.absent() : Value(chapter),
      downloaded: Value(downloaded),
      addedAt: Value(addedAt),
    );
  }

  factory LocalMediaData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMediaData(
      id: serializer.fromJson<int>(json['id']),
      path: serializer.fromJson<String>(json['path']),
      title: serializer.fromJson<String>(json['title']),
      kind: serializer.fromJson<String>(json['kind']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      workId: serializer.fromJson<int?>(json['workId']),
      chapter: serializer.fromJson<double?>(json['chapter']),
      downloaded: serializer.fromJson<bool>(json['downloaded']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'path': serializer.toJson<String>(path),
      'title': serializer.toJson<String>(title),
      'kind': serializer.toJson<String>(kind),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'workId': serializer.toJson<int?>(workId),
      'chapter': serializer.toJson<double?>(chapter),
      'downloaded': serializer.toJson<bool>(downloaded),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  LocalMediaData copyWith({
    int? id,
    String? path,
    String? title,
    String? kind,
    Value<int?> sizeBytes = const Value.absent(),
    Value<int?> workId = const Value.absent(),
    Value<double?> chapter = const Value.absent(),
    bool? downloaded,
    DateTime? addedAt,
  }) => LocalMediaData(
    id: id ?? this.id,
    path: path ?? this.path,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    workId: workId.present ? workId.value : this.workId,
    chapter: chapter.present ? chapter.value : this.chapter,
    downloaded: downloaded ?? this.downloaded,
    addedAt: addedAt ?? this.addedAt,
  );
  LocalMediaData copyWithCompanion(LocalMediaCompanion data) {
    return LocalMediaData(
      id: data.id.present ? data.id.value : this.id,
      path: data.path.present ? data.path.value : this.path,
      title: data.title.present ? data.title.value : this.title,
      kind: data.kind.present ? data.kind.value : this.kind,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      workId: data.workId.present ? data.workId.value : this.workId,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      downloaded: data.downloaded.present ? data.downloaded.value : this.downloaded,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMediaData(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('workId: $workId, ')
          ..write('chapter: $chapter, ')
          ..write('downloaded: $downloaded, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, path, title, kind, sizeBytes, workId, chapter, downloaded, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMediaData &&
          other.id == this.id &&
          other.path == this.path &&
          other.title == this.title &&
          other.kind == this.kind &&
          other.sizeBytes == this.sizeBytes &&
          other.workId == this.workId &&
          other.chapter == this.chapter &&
          other.downloaded == this.downloaded &&
          other.addedAt == this.addedAt);
}

class LocalMediaCompanion extends UpdateCompanion<LocalMediaData> {
  final Value<int> id;
  final Value<String> path;
  final Value<String> title;
  final Value<String> kind;
  final Value<int?> sizeBytes;
  final Value<int?> workId;
  final Value<double?> chapter;
  final Value<bool> downloaded;
  final Value<DateTime> addedAt;
  const LocalMediaCompanion({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.title = const Value.absent(),
    this.kind = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.workId = const Value.absent(),
    this.chapter = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  LocalMediaCompanion.insert({
    this.id = const Value.absent(),
    required String path,
    required String title,
    required String kind,
    this.sizeBytes = const Value.absent(),
    this.workId = const Value.absent(),
    this.chapter = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.addedAt = const Value.absent(),
  }) : path = Value(path),
       title = Value(title),
       kind = Value(kind);
  static Insertable<LocalMediaData> custom({
    Expression<int>? id,
    Expression<String>? path,
    Expression<String>? title,
    Expression<String>? kind,
    Expression<int>? sizeBytes,
    Expression<int>? workId,
    Expression<double>? chapter,
    Expression<bool>? downloaded,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (path != null) 'path': path,
      if (title != null) 'title': title,
      if (kind != null) 'kind': kind,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (workId != null) 'work_id': workId,
      if (chapter != null) 'chapter': chapter,
      if (downloaded != null) 'downloaded': downloaded,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  LocalMediaCompanion copyWith({
    Value<int>? id,
    Value<String>? path,
    Value<String>? title,
    Value<String>? kind,
    Value<int?>? sizeBytes,
    Value<int?>? workId,
    Value<double?>? chapter,
    Value<bool>? downloaded,
    Value<DateTime>? addedAt,
  }) {
    return LocalMediaCompanion(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      workId: workId ?? this.workId,
      chapter: chapter ?? this.chapter,
      downloaded: downloaded ?? this.downloaded,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<double>(chapter.value);
    }
    if (downloaded.present) {
      map['downloaded'] = Variable<bool>(downloaded.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMediaCompanion(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('workId: $workId, ')
          ..write('chapter: $chapter, ')
          ..write('downloaded: $downloaded, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

class $ReadingProgressTable extends ReadingProgress
    with TableInfo<$ReadingProgressTable, ReadingProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaIdMeta = const VerificationMeta('mediaId');
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES local_media (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta('pageCount');
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [mediaId, page, pageCount, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingProgressData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_id')) {
      context.handle(_mediaIdMeta, mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta));
    }
    if (data.containsKey('page')) {
      context.handle(_pageMeta, page.isAcceptableOrUnknown(data['page']!, _pageMeta));
    } else if (isInserting) {
      context.missing(_pageMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(_pageCountMeta, pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta));
    } else if (isInserting) {
      context.missing(_pageCountMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaId};
  @override
  ReadingProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingProgressData(
      mediaId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}media_id'])!,
      page: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}page'])!,
      pageCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}page_count'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadingProgressTable createAlias(String alias) {
    return $ReadingProgressTable(attachedDatabase, alias);
  }
}

class ReadingProgressData extends DataClass implements Insertable<ReadingProgressData> {
  final int mediaId;
  final int page;
  final int pageCount;
  final DateTime updatedAt;
  const ReadingProgressData({
    required this.mediaId,
    required this.page,
    required this.pageCount,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_id'] = Variable<int>(mediaId);
    map['page'] = Variable<int>(page);
    map['page_count'] = Variable<int>(pageCount);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReadingProgressCompanion toCompanion(bool nullToAbsent) {
    return ReadingProgressCompanion(
      mediaId: Value(mediaId),
      page: Value(page),
      pageCount: Value(pageCount),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingProgressData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingProgressData(
      mediaId: serializer.fromJson<int>(json['mediaId']),
      page: serializer.fromJson<int>(json['page']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaId': serializer.toJson<int>(mediaId),
      'page': serializer.toJson<int>(page),
      'pageCount': serializer.toJson<int>(pageCount),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReadingProgressData copyWith({int? mediaId, int? page, int? pageCount, DateTime? updatedAt}) =>
      ReadingProgressData(
        mediaId: mediaId ?? this.mediaId,
        page: page ?? this.page,
        pageCount: pageCount ?? this.pageCount,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ReadingProgressData copyWithCompanion(ReadingProgressCompanion data) {
    return ReadingProgressData(
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      page: data.page.present ? data.page.value : this.page,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgressData(')
          ..write('mediaId: $mediaId, ')
          ..write('page: $page, ')
          ..write('pageCount: $pageCount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(mediaId, page, pageCount, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingProgressData &&
          other.mediaId == this.mediaId &&
          other.page == this.page &&
          other.pageCount == this.pageCount &&
          other.updatedAt == this.updatedAt);
}

class ReadingProgressCompanion extends UpdateCompanion<ReadingProgressData> {
  final Value<int> mediaId;
  final Value<int> page;
  final Value<int> pageCount;
  final Value<DateTime> updatedAt;
  const ReadingProgressCompanion({
    this.mediaId = const Value.absent(),
    this.page = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ReadingProgressCompanion.insert({
    this.mediaId = const Value.absent(),
    required int page,
    required int pageCount,
    this.updatedAt = const Value.absent(),
  }) : page = Value(page),
       pageCount = Value(pageCount);
  static Insertable<ReadingProgressData> custom({
    Expression<int>? mediaId,
    Expression<int>? page,
    Expression<int>? pageCount,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (mediaId != null) 'media_id': mediaId,
      if (page != null) 'page': page,
      if (pageCount != null) 'page_count': pageCount,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ReadingProgressCompanion copyWith({
    Value<int>? mediaId,
    Value<int>? page,
    Value<int>? pageCount,
    Value<DateTime>? updatedAt,
  }) {
    return ReadingProgressCompanion(
      mediaId: mediaId ?? this.mediaId,
      page: page ?? this.page,
      pageCount: pageCount ?? this.pageCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgressCompanion(')
          ..write('mediaId: $mediaId, ')
          ..write('page: $page, ')
          ..write('pageCount: $pageCount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DownloadJobsTable extends DownloadJobs with TableInfo<$DownloadJobsTable, DownloadJob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta('filePath');
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('queued'),
  );
  static const VerificationMeta _receivedMeta = const VerificationMeta('received');
  @override
  late final GeneratedColumn<int> received = GeneratedColumn<int>(
    'received',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
    'etag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    url,
    filePath,
    title,
    state,
    received,
    total,
    etag,
    error,
    workId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_jobs';
  @override
  VerificationContext validateIntegrity(Insertable<DownloadJob> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('url')) {
      context.handle(_urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(_filePathMeta, filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta));
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('state')) {
      context.handle(_stateMeta, state.isAcceptableOrUnknown(data['state']!, _stateMeta));
    }
    if (data.containsKey('received')) {
      context.handle(_receivedMeta, received.isAcceptableOrUnknown(data['received']!, _receivedMeta));
    }
    if (data.containsKey('total')) {
      context.handle(_totalMeta, total.isAcceptableOrUnknown(data['total']!, _totalMeta));
    }
    if (data.containsKey('etag')) {
      context.handle(_etagMeta, etag.isAcceptableOrUnknown(data['etag']!, _etagMeta));
    }
    if (data.containsKey('error')) {
      context.handle(_errorMeta, error.isAcceptableOrUnknown(data['error']!, _errorMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DownloadJob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadJob(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      url: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      filePath: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}file_path'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      state: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      received: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}received'])!,
      total: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}total']),
      etag: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}etag']),
      error: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}error']),
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id']),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DownloadJobsTable createAlias(String alias) {
    return $DownloadJobsTable(attachedDatabase, alias);
  }
}

class DownloadJob extends DataClass implements Insertable<DownloadJob> {
  final int id;
  final String url;
  final String filePath;
  final String title;

  /// queued, running, paused, done, failed, canceled.
  final String state;
  final int received;
  final int? total;
  final String? etag;
  final String? error;
  final int? workId;
  final DateTime createdAt;
  const DownloadJob({
    required this.id,
    required this.url,
    required this.filePath,
    required this.title,
    required this.state,
    required this.received,
    this.total,
    this.etag,
    this.error,
    this.workId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['url'] = Variable<String>(url);
    map['file_path'] = Variable<String>(filePath);
    map['title'] = Variable<String>(title);
    map['state'] = Variable<String>(state);
    map['received'] = Variable<int>(received);
    if (!nullToAbsent || total != null) {
      map['total'] = Variable<int>(total);
    }
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    if (!nullToAbsent || workId != null) {
      map['work_id'] = Variable<int>(workId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DownloadJobsCompanion toCompanion(bool nullToAbsent) {
    return DownloadJobsCompanion(
      id: Value(id),
      url: Value(url),
      filePath: Value(filePath),
      title: Value(title),
      state: Value(state),
      received: Value(received),
      total: total == null && nullToAbsent ? const Value.absent() : Value(total),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      error: error == null && nullToAbsent ? const Value.absent() : Value(error),
      workId: workId == null && nullToAbsent ? const Value.absent() : Value(workId),
      createdAt: Value(createdAt),
    );
  }

  factory DownloadJob.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadJob(
      id: serializer.fromJson<int>(json['id']),
      url: serializer.fromJson<String>(json['url']),
      filePath: serializer.fromJson<String>(json['filePath']),
      title: serializer.fromJson<String>(json['title']),
      state: serializer.fromJson<String>(json['state']),
      received: serializer.fromJson<int>(json['received']),
      total: serializer.fromJson<int?>(json['total']),
      etag: serializer.fromJson<String?>(json['etag']),
      error: serializer.fromJson<String?>(json['error']),
      workId: serializer.fromJson<int?>(json['workId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'url': serializer.toJson<String>(url),
      'filePath': serializer.toJson<String>(filePath),
      'title': serializer.toJson<String>(title),
      'state': serializer.toJson<String>(state),
      'received': serializer.toJson<int>(received),
      'total': serializer.toJson<int?>(total),
      'etag': serializer.toJson<String?>(etag),
      'error': serializer.toJson<String?>(error),
      'workId': serializer.toJson<int?>(workId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DownloadJob copyWith({
    int? id,
    String? url,
    String? filePath,
    String? title,
    String? state,
    int? received,
    Value<int?> total = const Value.absent(),
    Value<String?> etag = const Value.absent(),
    Value<String?> error = const Value.absent(),
    Value<int?> workId = const Value.absent(),
    DateTime? createdAt,
  }) => DownloadJob(
    id: id ?? this.id,
    url: url ?? this.url,
    filePath: filePath ?? this.filePath,
    title: title ?? this.title,
    state: state ?? this.state,
    received: received ?? this.received,
    total: total.present ? total.value : this.total,
    etag: etag.present ? etag.value : this.etag,
    error: error.present ? error.value : this.error,
    workId: workId.present ? workId.value : this.workId,
    createdAt: createdAt ?? this.createdAt,
  );
  DownloadJob copyWithCompanion(DownloadJobsCompanion data) {
    return DownloadJob(
      id: data.id.present ? data.id.value : this.id,
      url: data.url.present ? data.url.value : this.url,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      title: data.title.present ? data.title.value : this.title,
      state: data.state.present ? data.state.value : this.state,
      received: data.received.present ? data.received.value : this.received,
      total: data.total.present ? data.total.value : this.total,
      etag: data.etag.present ? data.etag.value : this.etag,
      error: data.error.present ? data.error.value : this.error,
      workId: data.workId.present ? data.workId.value : this.workId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadJob(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('filePath: $filePath, ')
          ..write('title: $title, ')
          ..write('state: $state, ')
          ..write('received: $received, ')
          ..write('total: $total, ')
          ..write('etag: $etag, ')
          ..write('error: $error, ')
          ..write('workId: $workId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, url, filePath, title, state, received, total, etag, error, workId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadJob &&
          other.id == this.id &&
          other.url == this.url &&
          other.filePath == this.filePath &&
          other.title == this.title &&
          other.state == this.state &&
          other.received == this.received &&
          other.total == this.total &&
          other.etag == this.etag &&
          other.error == this.error &&
          other.workId == this.workId &&
          other.createdAt == this.createdAt);
}

class DownloadJobsCompanion extends UpdateCompanion<DownloadJob> {
  final Value<int> id;
  final Value<String> url;
  final Value<String> filePath;
  final Value<String> title;
  final Value<String> state;
  final Value<int> received;
  final Value<int?> total;
  final Value<String?> etag;
  final Value<String?> error;
  final Value<int?> workId;
  final Value<DateTime> createdAt;
  const DownloadJobsCompanion({
    this.id = const Value.absent(),
    this.url = const Value.absent(),
    this.filePath = const Value.absent(),
    this.title = const Value.absent(),
    this.state = const Value.absent(),
    this.received = const Value.absent(),
    this.total = const Value.absent(),
    this.etag = const Value.absent(),
    this.error = const Value.absent(),
    this.workId = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DownloadJobsCompanion.insert({
    this.id = const Value.absent(),
    required String url,
    required String filePath,
    required String title,
    this.state = const Value.absent(),
    this.received = const Value.absent(),
    this.total = const Value.absent(),
    this.etag = const Value.absent(),
    this.error = const Value.absent(),
    this.workId = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : url = Value(url),
       filePath = Value(filePath),
       title = Value(title);
  static Insertable<DownloadJob> custom({
    Expression<int>? id,
    Expression<String>? url,
    Expression<String>? filePath,
    Expression<String>? title,
    Expression<String>? state,
    Expression<int>? received,
    Expression<int>? total,
    Expression<String>? etag,
    Expression<String>? error,
    Expression<int>? workId,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      if (filePath != null) 'file_path': filePath,
      if (title != null) 'title': title,
      if (state != null) 'state': state,
      if (received != null) 'received': received,
      if (total != null) 'total': total,
      if (etag != null) 'etag': etag,
      if (error != null) 'error': error,
      if (workId != null) 'work_id': workId,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DownloadJobsCompanion copyWith({
    Value<int>? id,
    Value<String>? url,
    Value<String>? filePath,
    Value<String>? title,
    Value<String>? state,
    Value<int>? received,
    Value<int?>? total,
    Value<String?>? etag,
    Value<String?>? error,
    Value<int?>? workId,
    Value<DateTime>? createdAt,
  }) {
    return DownloadJobsCompanion(
      id: id ?? this.id,
      url: url ?? this.url,
      filePath: filePath ?? this.filePath,
      title: title ?? this.title,
      state: state ?? this.state,
      received: received ?? this.received,
      total: total ?? this.total,
      etag: etag ?? this.etag,
      error: error ?? this.error,
      workId: workId ?? this.workId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (received.present) {
      map['received'] = Variable<int>(received.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadJobsCompanion(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('filePath: $filePath, ')
          ..write('title: $title, ')
          ..write('state: $state, ')
          ..write('received: $received, ')
          ..write('total: $total, ')
          ..write('etag: $etag, ')
          ..write('error: $error, ')
          ..write('workId: $workId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ReadingSourcesTable extends ReadingSources with TableInfo<$ReadingSourcesTable, ReadingSource> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _workIdMeta = const VerificationMeta('workId');
  @override
  late final GeneratedColumn<int> workId = GeneratedColumn<int>(
    'work_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES works (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta('checkedAt');
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, workId, name, url, language, type, checkedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_sources';
  @override
  VerificationContext validateIntegrity(Insertable<ReadingSource> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('work_id')) {
      context.handle(_workIdMeta, workId.isAcceptableOrUnknown(data['work_id']!, _workIdMeta));
    } else if (isInserting) {
      context.missing(_workIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('url')) {
      context.handle(_urlMeta, url.isAcceptableOrUnknown(data['url']!, _urlMeta));
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta, language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('checked_at')) {
      context.handle(_checkedAtMeta, checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workId, url},
  ];
  @override
  ReadingSource map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingSource(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      workId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      url: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}url'])!,
      language: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}language']),
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      )!,
    );
  }

  @override
  $ReadingSourcesTable createAlias(String alias) {
    return $ReadingSourcesTable(attachedDatabase, alias);
  }
}

class ReadingSource extends DataClass implements Insertable<ReadingSource> {
  final int id;
  final int workId;
  final String name;
  final String url;
  final String? language;

  /// official, catalog, user.
  final String type;
  final DateTime checkedAt;
  const ReadingSource({
    required this.id,
    required this.workId,
    required this.name,
    required this.url,
    this.language,
    required this.type,
    required this.checkedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['work_id'] = Variable<int>(workId);
    map['name'] = Variable<String>(name);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    map['type'] = Variable<String>(type);
    map['checked_at'] = Variable<DateTime>(checkedAt);
    return map;
  }

  ReadingSourcesCompanion toCompanion(bool nullToAbsent) {
    return ReadingSourcesCompanion(
      id: Value(id),
      workId: Value(workId),
      name: Value(name),
      url: Value(url),
      language: language == null && nullToAbsent ? const Value.absent() : Value(language),
      type: Value(type),
      checkedAt: Value(checkedAt),
    );
  }

  factory ReadingSource.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingSource(
      id: serializer.fromJson<int>(json['id']),
      workId: serializer.fromJson<int>(json['workId']),
      name: serializer.fromJson<String>(json['name']),
      url: serializer.fromJson<String>(json['url']),
      language: serializer.fromJson<String?>(json['language']),
      type: serializer.fromJson<String>(json['type']),
      checkedAt: serializer.fromJson<DateTime>(json['checkedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'workId': serializer.toJson<int>(workId),
      'name': serializer.toJson<String>(name),
      'url': serializer.toJson<String>(url),
      'language': serializer.toJson<String?>(language),
      'type': serializer.toJson<String>(type),
      'checkedAt': serializer.toJson<DateTime>(checkedAt),
    };
  }

  ReadingSource copyWith({
    int? id,
    int? workId,
    String? name,
    String? url,
    Value<String?> language = const Value.absent(),
    String? type,
    DateTime? checkedAt,
  }) => ReadingSource(
    id: id ?? this.id,
    workId: workId ?? this.workId,
    name: name ?? this.name,
    url: url ?? this.url,
    language: language.present ? language.value : this.language,
    type: type ?? this.type,
    checkedAt: checkedAt ?? this.checkedAt,
  );
  ReadingSource copyWithCompanion(ReadingSourcesCompanion data) {
    return ReadingSource(
      id: data.id.present ? data.id.value : this.id,
      workId: data.workId.present ? data.workId.value : this.workId,
      name: data.name.present ? data.name.value : this.name,
      url: data.url.present ? data.url.value : this.url,
      language: data.language.present ? data.language.value : this.language,
      type: data.type.present ? data.type.value : this.type,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingSource(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('language: $language, ')
          ..write('type: $type, ')
          ..write('checkedAt: $checkedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, workId, name, url, language, type, checkedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingSource &&
          other.id == this.id &&
          other.workId == this.workId &&
          other.name == this.name &&
          other.url == this.url &&
          other.language == this.language &&
          other.type == this.type &&
          other.checkedAt == this.checkedAt);
}

class ReadingSourcesCompanion extends UpdateCompanion<ReadingSource> {
  final Value<int> id;
  final Value<int> workId;
  final Value<String> name;
  final Value<String> url;
  final Value<String?> language;
  final Value<String> type;
  final Value<DateTime> checkedAt;
  const ReadingSourcesCompanion({
    this.id = const Value.absent(),
    this.workId = const Value.absent(),
    this.name = const Value.absent(),
    this.url = const Value.absent(),
    this.language = const Value.absent(),
    this.type = const Value.absent(),
    this.checkedAt = const Value.absent(),
  });
  ReadingSourcesCompanion.insert({
    this.id = const Value.absent(),
    required int workId,
    required String name,
    required String url,
    this.language = const Value.absent(),
    required String type,
    this.checkedAt = const Value.absent(),
  }) : workId = Value(workId),
       name = Value(name),
       url = Value(url),
       type = Value(type);
  static Insertable<ReadingSource> custom({
    Expression<int>? id,
    Expression<int>? workId,
    Expression<String>? name,
    Expression<String>? url,
    Expression<String>? language,
    Expression<String>? type,
    Expression<DateTime>? checkedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workId != null) 'work_id': workId,
      if (name != null) 'name': name,
      if (url != null) 'url': url,
      if (language != null) 'language': language,
      if (type != null) 'type': type,
      if (checkedAt != null) 'checked_at': checkedAt,
    });
  }

  ReadingSourcesCompanion copyWith({
    Value<int>? id,
    Value<int>? workId,
    Value<String>? name,
    Value<String>? url,
    Value<String?>? language,
    Value<String>? type,
    Value<DateTime>? checkedAt,
  }) {
    return ReadingSourcesCompanion(
      id: id ?? this.id,
      workId: workId ?? this.workId,
      name: name ?? this.name,
      url: url ?? this.url,
      language: language ?? this.language,
      type: type ?? this.type,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (workId.present) {
      map['work_id'] = Variable<int>(workId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingSourcesCompanion(')
          ..write('id: $id, ')
          ..write('workId: $workId, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('language: $language, ')
          ..write('type: $type, ')
          ..write('checkedAt: $checkedAt')
          ..write(')'))
        .toString();
  }
}

class $SubscriptionsTable extends Subscriptions with TableInfo<$SubscriptionsTable, Subscription> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [kind, target, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(Insertable<Subscription> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('target')) {
      context.handle(_targetMeta, target.isAcceptableOrUnknown(data['target']!, _targetMeta));
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kind, target};
  @override
  Subscription map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Subscription(
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      target: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}target'])!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }
}

class Subscription extends DataClass implements Insertable<Subscription> {
  final String kind;
  final String target;
  final DateTime createdAt;
  const Subscription({required this.kind, required this.target, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind'] = Variable<String>(kind);
    map['target'] = Variable<String>(target);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(kind: Value(kind), target: Value(target), createdAt: Value(createdAt));
  }

  factory Subscription.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Subscription(
      kind: serializer.fromJson<String>(json['kind']),
      target: serializer.fromJson<String>(json['target']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(kind),
      'target': serializer.toJson<String>(target),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Subscription copyWith({String? kind, String? target, DateTime? createdAt}) => Subscription(
    kind: kind ?? this.kind,
    target: target ?? this.target,
    createdAt: createdAt ?? this.createdAt,
  );
  Subscription copyWithCompanion(SubscriptionsCompanion data) {
    return Subscription(
      kind: data.kind.present ? data.kind.value : this.kind,
      target: data.target.present ? data.target.value : this.target,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Subscription(')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kind, target, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Subscription &&
          other.kind == this.kind &&
          other.target == this.target &&
          other.createdAt == this.createdAt);
}

class SubscriptionsCompanion extends UpdateCompanion<Subscription> {
  final Value<String> kind;
  final Value<String> target;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SubscriptionsCompanion({
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    required String kind,
    required String target,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : kind = Value(kind),
       target = Value(target);
  static Insertable<Subscription> custom({
    Expression<String>? kind,
    Expression<String>? target,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (target != null) 'target': target,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<String>? kind,
    Value<String>? target,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SubscriptionsCompanion(
      kind: kind ?? this.kind,
      target: target ?? this.target,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTable extends Notifications with TableInfo<$NotificationsTable, AppNotification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _dedupeKeyMeta = const VerificationMeta('dedupeKey');
  @override
  late final GeneratedColumn<String> dedupeKey = GeneratedColumn<String>(
    'dedupe_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readMeta = const VerificationMeta('read');
  @override
  late final GeneratedColumn<bool> read = GeneratedColumn<bool>(
    'read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("read" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _shownMeta = const VerificationMeta('shown');
  @override
  late final GeneratedColumn<bool> shown = GeneratedColumn<bool>(
    'shown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("shown" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, dedupeKey, kind, title, body, route, read, shown, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(Insertable<AppNotification> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('dedupe_key')) {
      context.handle(_dedupeKeyMeta, dedupeKey.isAcceptableOrUnknown(data['dedupe_key']!, _dedupeKeyMeta));
    } else if (isInserting) {
      context.missing(_dedupeKeyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('route')) {
      context.handle(_routeMeta, route.isAcceptableOrUnknown(data['route']!, _routeMeta));
    }
    if (data.containsKey('read')) {
      context.handle(_readMeta, read.isAcceptableOrUnknown(data['read']!, _readMeta));
    }
    if (data.containsKey('shown')) {
      context.handle(_shownMeta, shown.isAcceptableOrUnknown(data['shown']!, _shownMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppNotification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppNotification(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      dedupeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupe_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      route: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}route']),
      read: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}read'])!,
      shown: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}shown'])!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationsTable createAlias(String alias) {
    return $NotificationsTable(attachedDatabase, alias);
  }
}

class AppNotification extends DataClass implements Insertable<AppNotification> {
  final int id;

  /// Уникальный ключ события: защищает от повторных уведомлений.
  final String dedupeKey;
  final String kind;
  final String title;
  final String body;
  final String? route;
  final bool read;
  final bool shown;
  final DateTime createdAt;
  const AppNotification({
    required this.id,
    required this.dedupeKey,
    required this.kind,
    required this.title,
    required this.body,
    this.route,
    required this.read,
    required this.shown,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['dedupe_key'] = Variable<String>(dedupeKey);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || route != null) {
      map['route'] = Variable<String>(route);
    }
    map['read'] = Variable<bool>(read);
    map['shown'] = Variable<bool>(shown);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NotificationsCompanion toCompanion(bool nullToAbsent) {
    return NotificationsCompanion(
      id: Value(id),
      dedupeKey: Value(dedupeKey),
      kind: Value(kind),
      title: Value(title),
      body: Value(body),
      route: route == null && nullToAbsent ? const Value.absent() : Value(route),
      read: Value(read),
      shown: Value(shown),
      createdAt: Value(createdAt),
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppNotification(
      id: serializer.fromJson<int>(json['id']),
      dedupeKey: serializer.fromJson<String>(json['dedupeKey']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      route: serializer.fromJson<String?>(json['route']),
      read: serializer.fromJson<bool>(json['read']),
      shown: serializer.fromJson<bool>(json['shown']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dedupeKey': serializer.toJson<String>(dedupeKey),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'route': serializer.toJson<String?>(route),
      'read': serializer.toJson<bool>(read),
      'shown': serializer.toJson<bool>(shown),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AppNotification copyWith({
    int? id,
    String? dedupeKey,
    String? kind,
    String? title,
    String? body,
    Value<String?> route = const Value.absent(),
    bool? read,
    bool? shown,
    DateTime? createdAt,
  }) => AppNotification(
    id: id ?? this.id,
    dedupeKey: dedupeKey ?? this.dedupeKey,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    body: body ?? this.body,
    route: route.present ? route.value : this.route,
    read: read ?? this.read,
    shown: shown ?? this.shown,
    createdAt: createdAt ?? this.createdAt,
  );
  AppNotification copyWithCompanion(NotificationsCompanion data) {
    return AppNotification(
      id: data.id.present ? data.id.value : this.id,
      dedupeKey: data.dedupeKey.present ? data.dedupeKey.value : this.dedupeKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      route: data.route.present ? data.route.value : this.route,
      read: data.read.present ? data.read.value : this.read,
      shown: data.shown.present ? data.shown.value : this.shown,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppNotification(')
          ..write('id: $id, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('route: $route, ')
          ..write('read: $read, ')
          ..write('shown: $shown, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dedupeKey, kind, title, body, route, read, shown, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppNotification &&
          other.id == this.id &&
          other.dedupeKey == this.dedupeKey &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.body == this.body &&
          other.route == this.route &&
          other.read == this.read &&
          other.shown == this.shown &&
          other.createdAt == this.createdAt);
}

class NotificationsCompanion extends UpdateCompanion<AppNotification> {
  final Value<int> id;
  final Value<String> dedupeKey;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> body;
  final Value<String?> route;
  final Value<bool> read;
  final Value<bool> shown;
  final Value<DateTime> createdAt;
  const NotificationsCompanion({
    this.id = const Value.absent(),
    this.dedupeKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.route = const Value.absent(),
    this.read = const Value.absent(),
    this.shown = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  NotificationsCompanion.insert({
    this.id = const Value.absent(),
    required String dedupeKey,
    required String kind,
    required String title,
    required String body,
    this.route = const Value.absent(),
    this.read = const Value.absent(),
    this.shown = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : dedupeKey = Value(dedupeKey),
       kind = Value(kind),
       title = Value(title),
       body = Value(body);
  static Insertable<AppNotification> custom({
    Expression<int>? id,
    Expression<String>? dedupeKey,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? route,
    Expression<bool>? read,
    Expression<bool>? shown,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dedupeKey != null) 'dedupe_key': dedupeKey,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (route != null) 'route': route,
      if (read != null) 'read': read,
      if (shown != null) 'shown': shown,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  NotificationsCompanion copyWith({
    Value<int>? id,
    Value<String>? dedupeKey,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? body,
    Value<String?>? route,
    Value<bool>? read,
    Value<bool>? shown,
    Value<DateTime>? createdAt,
  }) {
    return NotificationsCompanion(
      id: id ?? this.id,
      dedupeKey: dedupeKey ?? this.dedupeKey,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      body: body ?? this.body,
      route: route ?? this.route,
      read: read ?? this.read,
      shown: shown ?? this.shown,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dedupeKey.present) {
      map['dedupe_key'] = Variable<String>(dedupeKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (read.present) {
      map['read'] = Variable<bool>(read.value);
    }
    if (shown.present) {
      map['shown'] = Variable<bool>(shown.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsCompanion(')
          ..write('id: $id, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('route: $route, ')
          ..write('read: $read, ')
          ..write('shown: $shown, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SettingsTableTable extends SettingsTable with TableInfo<$SettingsTableTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SettingRow && other.key == this.key && other.value == this.value);
}

class SettingsTableCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsTableCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState with TableInfo<$SyncStateTable, SyncRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(Insertable<SyncRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncRow extends DataClass implements Insertable<SyncRow> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const SyncRow({required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(key: Value(key), value: Value(value), updatedAt: Value(updatedAt));
  }

  factory SyncRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncRow copyWith({String? key, String? value, DateTime? updatedAt}) =>
      SyncRow(key: key ?? this.key, value: value ?? this.value, updatedAt: updatedAt ?? this.updatedAt);
  SyncRow copyWithCompanion(SyncStateCompanion data) {
    return SyncRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class SyncStateCompanion extends UpdateCompanion<SyncRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $WorksTable works = $WorksTable(this);
  late final $WorkTitlesTable workTitles = $WorkTitlesTable(this);
  late final $WorkExternalIdsTable workExternalIds = $WorkExternalIdsTable(this);
  late final $GenresTable genres = $GenresTable(this);
  late final $WorkGenresTable workGenres = $WorkGenresTable(this);
  late final $WorkAnimeTable workAnime = $WorkAnimeTable(this);
  late final $AnimeVideosTable animeVideos = $AnimeVideosTable(this);
  late final $WebPlacesTable webPlaces = $WebPlacesTable(this);
  late final $ChaptersTable chapters = $ChaptersTable(this);
  late final $ChapterProgressTable chapterProgress = $ChapterProgressTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $WebHistoryTable webHistory = $WebHistoryTable(this);
  late final $DubProjectsTable dubProjects = $DubProjectsTable(this);
  late final $ChannelsTable channels = $ChannelsTable(this);
  late final $VideosTable videos = $VideosTable(this);
  late final $MatchCorrectionsTable matchCorrections = $MatchCorrectionsTable(this);
  late final $LibraryEntriesTable libraryEntries = $LibraryEntriesTable(this);
  late final $AnimeEntriesTable animeEntries = $AnimeEntriesTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $CollectionEntriesTable collectionEntries = $CollectionEntriesTable(this);
  late final $PlaybackProgressTable playbackProgress = $PlaybackProgressTable(this);
  late final $WatchHistoryTable watchHistory = $WatchHistoryTable(this);
  late final $LocalMediaTable localMedia = $LocalMediaTable(this);
  late final $ReadingProgressTable readingProgress = $ReadingProgressTable(this);
  late final $DownloadJobsTable downloadJobs = $DownloadJobsTable(this);
  late final $ReadingSourcesTable readingSources = $ReadingSourcesTable(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final $NotificationsTable notifications = $NotificationsTable(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final Index worksKind = Index('works_kind', 'CREATE INDEX works_kind ON works (kind)');
  late final Index worksUpdated = Index('works_updated', 'CREATE INDEX works_updated ON works (updated_at)');
  late final Index titlesNorm = Index('titles_norm', 'CREATE INDEX titles_norm ON work_titles (norm)');
  late final Index workGenresGenre = Index(
    'work_genres_genre',
    'CREATE INDEX work_genres_genre ON work_genres (genre_id)',
  );
  late final Index chaptersWork = Index(
    'chapters_work',
    'CREATE INDEX chapters_work ON chapters (work_id, language)',
  );
  late final Index webHistoryAt = Index(
    'web_history_at',
    'CREATE INDEX web_history_at ON web_history (visited_at)',
  );
  late final Index videosChannel = Index(
    'videos_channel',
    'CREATE INDEX videos_channel ON videos (channel_id, published_at)',
  );
  late final Index videosWork = Index('videos_work', 'CREATE INDEX videos_work ON videos (work_id)');
  late final Index videosPublished = Index(
    'videos_published',
    'CREATE INDEX videos_published ON videos (published_at)',
  );
  late final Index playbackUpdated = Index(
    'playback_updated',
    'CREATE INDEX playback_updated ON playback_progress (updated_at)',
  );
  late final Index historyAt = Index('history_at', 'CREATE INDEX history_at ON watch_history (watched_at)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    works,
    workTitles,
    workExternalIds,
    genres,
    workGenres,
    workAnime,
    animeVideos,
    webPlaces,
    chapters,
    chapterProgress,
    bookmarks,
    webHistory,
    dubProjects,
    channels,
    videos,
    matchCorrections,
    libraryEntries,
    animeEntries,
    collections,
    collectionEntries,
    playbackProgress,
    watchHistory,
    localMedia,
    readingProgress,
    downloadJobs,
    readingSources,
    subscriptions,
    notifications,
    settingsTable,
    syncState,
    worksKind,
    worksUpdated,
    titlesNorm,
    workGenresGenre,
    chaptersWork,
    webHistoryAt,
    videosChannel,
    videosWork,
    videosPublished,
    playbackUpdated,
    historyAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('work_titles', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('work_external_ids', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('work_genres', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('genres', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('work_genres', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('work_anime', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('chapters', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('dub_projects', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('channels', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('videos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('videos', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('videos', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('match_corrections', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('library_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('collections', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('collection_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('collection_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('local_media', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('local_media', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('reading_progress', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('download_jobs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('works', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('reading_sources', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$WorksTableCreateCompanionBuilder = WorksCompanion Function({
  Value<int> id,
  required String title,
  Value<String?> titleRu,
  Value<String?> titleEn,
  Value<String?> titleOriginal,
  Value<String> kind,
  Value<String?> status,
  Value<int?> year,
  Value<String?> author,
  Value<String?> artist,
  Value<String?> coverUrl,
  Value<String?> description,
  Value<String?> descriptionEn,
  Value<double?> score,
  Value<int?> chapters,
  Value<int?> popularityRank,
  Value<String> source,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
});
typedef $$WorksTableUpdateCompanionBuilder = WorksCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String?> titleRu,
  Value<String?> titleEn,
  Value<String?> titleOriginal,
  Value<String> kind,
  Value<String?> status,
  Value<int?> year,
  Value<String?> author,
  Value<String?> artist,
  Value<String?> coverUrl,
  Value<String?> description,
  Value<String?> descriptionEn,
  Value<double?> score,
  Value<int?> chapters,
  Value<int?> popularityRank,
  Value<String> source,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
});

final class $$WorksTableReferences extends BaseReferences<_$AppDatabase, $WorksTable, Work> {
  $$WorksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WorkTitlesTable, List<WorkTitle>> _workTitlesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.workTitles, aliasName: 'works__id__work_titles__work_id');

  $$WorkTitlesTableProcessedTableManager get workTitlesRefs {
    final manager = $$WorkTitlesTableTableManager(
      $_db,
      $_db.workTitles,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_workTitlesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$WorkExternalIdsTable, List<WorkExternalId>> _workExternalIdsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.workExternalIds, aliasName: 'works__id__work_external_ids__work_id');

  $$WorkExternalIdsTableProcessedTableManager get workExternalIdsRefs {
    final manager = $$WorkExternalIdsTableTableManager(
      $_db,
      $_db.workExternalIds,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_workExternalIdsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$WorkGenresTable, List<WorkGenre>> _workGenresRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.workGenres, aliasName: 'works__id__work_genres__work_id');

  $$WorkGenresTableProcessedTableManager get workGenresRefs {
    final manager = $$WorkGenresTableTableManager(
      $_db,
      $_db.workGenres,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_workGenresRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$WorkAnimeTable, List<WorkAnimeData>> _workAnimeRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.workAnime, aliasName: 'works__id__work_anime__work_id');

  $$WorkAnimeTableProcessedTableManager get workAnimeRefs {
    final manager = $$WorkAnimeTableTableManager(
      $_db,
      $_db.workAnime,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_workAnimeRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ChaptersTable, List<Chapter>> _chaptersRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.chapters, aliasName: 'works__id__chapters__work_id');

  $$ChaptersTableProcessedTableManager get chaptersRefs {
    final manager = $$ChaptersTableTableManager(
      $_db,
      $_db.chapters,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_chaptersRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DubProjectsTable, List<DubProject>> _dubProjectsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.dubProjects, aliasName: 'works__id__dub_projects__work_id');

  $$DubProjectsTableProcessedTableManager get dubProjectsRefs {
    final manager = $$DubProjectsTableTableManager(
      $_db,
      $_db.dubProjects,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_dubProjectsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$MatchCorrectionsTable, List<MatchCorrection>> _matchCorrectionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.matchCorrections, aliasName: 'works__id__match_corrections__work_id');

  $$MatchCorrectionsTableProcessedTableManager get matchCorrectionsRefs {
    final manager = $$MatchCorrectionsTableTableManager(
      $_db,
      $_db.matchCorrections,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchCorrectionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LibraryEntriesTable, List<LibraryEntry>> _libraryEntriesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.libraryEntries, aliasName: 'works__id__library_entries__work_id');

  $$LibraryEntriesTableProcessedTableManager get libraryEntriesRefs {
    final manager = $$LibraryEntriesTableTableManager(
      $_db,
      $_db.libraryEntries,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_libraryEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CollectionEntriesTable, List<CollectionEntry>> _collectionEntriesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.collectionEntries,
    aliasName: 'works__id__collection_entries__work_id',
  );

  $$CollectionEntriesTableProcessedTableManager get collectionEntriesRefs {
    final manager = $$CollectionEntriesTableTableManager(
      $_db,
      $_db.collectionEntries,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_collectionEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LocalMediaTable, List<LocalMediaData>> _localMediaRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.localMedia, aliasName: 'works__id__local_media__work_id');

  $$LocalMediaTableProcessedTableManager get localMediaRefs {
    final manager = $$LocalMediaTableTableManager(
      $_db,
      $_db.localMedia,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_localMediaRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DownloadJobsTable, List<DownloadJob>> _downloadJobsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.downloadJobs, aliasName: 'works__id__download_jobs__work_id');

  $$DownloadJobsTableProcessedTableManager get downloadJobsRefs {
    final manager = $$DownloadJobsTableTableManager(
      $_db,
      $_db.downloadJobs,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_downloadJobsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ReadingSourcesTable, List<ReadingSource>> _readingSourcesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.readingSources, aliasName: 'works__id__reading_sources__work_id');

  $$ReadingSourcesTableProcessedTableManager get readingSourcesRefs {
    final manager = $$ReadingSourcesTableTableManager(
      $_db,
      $_db.readingSources,
    ).filter((f) => f.workId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_readingSourcesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$WorksTableFilterComposer extends Composer<_$AppDatabase, $WorksTable> {
  $$WorksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleRu =>
      $composableBuilder(column: $table.titleRu, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleOriginal =>
      $composableBuilder(column: $table.titleOriginal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get descriptionEn =>
      $composableBuilder(column: $table.descriptionEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get score =>
      $composableBuilder(column: $table.score, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get chapters =>
      $composableBuilder(column: $table.chapters, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get popularityRank =>
      $composableBuilder(column: $table.popularityRank, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> workTitlesRefs(Expression<bool> Function($$WorkTitlesTableFilterComposer f) f) {
    final $$WorkTitlesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workTitles,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkTitlesTableFilterComposer(
            $db: $db,
            $table: $db.workTitles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workExternalIdsRefs(Expression<bool> Function($$WorkExternalIdsTableFilterComposer f) f) {
    final $$WorkExternalIdsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workExternalIds,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkExternalIdsTableFilterComposer(
            $db: $db,
            $table: $db.workExternalIds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workGenresRefs(Expression<bool> Function($$WorkGenresTableFilterComposer f) f) {
    final $$WorkGenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workGenres,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkGenresTableFilterComposer(
            $db: $db,
            $table: $db.workGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workAnimeRefs(Expression<bool> Function($$WorkAnimeTableFilterComposer f) f) {
    final $$WorkAnimeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workAnime,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkAnimeTableFilterComposer(
            $db: $db,
            $table: $db.workAnime,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chaptersRefs(Expression<bool> Function($$ChaptersTableFilterComposer f) f) {
    final $$ChaptersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChaptersTableFilterComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dubProjectsRefs(Expression<bool> Function($$DubProjectsTableFilterComposer f) f) {
    final $$DubProjectsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dubProjects,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DubProjectsTableFilterComposer(
            $db: $db,
            $table: $db.dubProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchCorrectionsRefs(
    Expression<bool> Function($$MatchCorrectionsTableFilterComposer f) f,
  ) {
    final $$MatchCorrectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchCorrections,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MatchCorrectionsTableFilterComposer(
            $db: $db,
            $table: $db.matchCorrections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> libraryEntriesRefs(Expression<bool> Function($$LibraryEntriesTableFilterComposer f) f) {
    final $$LibraryEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.libraryEntries,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LibraryEntriesTableFilterComposer(
            $db: $db,
            $table: $db.libraryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> collectionEntriesRefs(
    Expression<bool> Function($$CollectionEntriesTableFilterComposer f) f,
  ) {
    final $$CollectionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionEntries,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.collectionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localMediaRefs(Expression<bool> Function($$LocalMediaTableFilterComposer f) f) {
    final $$LocalMediaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localMedia,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalMediaTableFilterComposer(
            $db: $db,
            $table: $db.localMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> downloadJobsRefs(Expression<bool> Function($$DownloadJobsTableFilterComposer f) f) {
    final $$DownloadJobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadJobs,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DownloadJobsTableFilterComposer(
            $db: $db,
            $table: $db.downloadJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> readingSourcesRefs(Expression<bool> Function($$ReadingSourcesTableFilterComposer f) f) {
    final $$ReadingSourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingSources,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ReadingSourcesTableFilterComposer(
            $db: $db,
            $table: $db.readingSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WorksTableOrderingComposer extends Composer<_$AppDatabase, $WorksTable> {
  $$WorksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleRu =>
      $composableBuilder(column: $table.titleRu, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleOriginal =>
      $composableBuilder(column: $table.titleOriginal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get descriptionEn =>
      $composableBuilder(column: $table.descriptionEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get score =>
      $composableBuilder(column: $table.score, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get chapters =>
      $composableBuilder(column: $table.chapters, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get popularityRank =>
      $composableBuilder(column: $table.popularityRank, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$WorksTableAnnotationComposer extends Composer<_$AppDatabase, $WorksTable> {
  $$WorksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleRu =>
      $composableBuilder(column: $table.titleRu, builder: (column) => column);

  GeneratedColumn<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => column);

  GeneratedColumn<String> get titleOriginal =>
      $composableBuilder(column: $table.titleOriginal, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get year => $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get descriptionEn =>
      $composableBuilder(column: $table.descriptionEn, builder: (column) => column);

  GeneratedColumn<double> get score => $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<int> get chapters =>
      $composableBuilder(column: $table.chapters, builder: (column) => column);

  GeneratedColumn<int> get popularityRank =>
      $composableBuilder(column: $table.popularityRank, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> workTitlesRefs<T extends Object>(
    Expression<T> Function($$WorkTitlesTableAnnotationComposer a) f,
  ) {
    final $$WorkTitlesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workTitles,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkTitlesTableAnnotationComposer(
            $db: $db,
            $table: $db.workTitles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workExternalIdsRefs<T extends Object>(
    Expression<T> Function($$WorkExternalIdsTableAnnotationComposer a) f,
  ) {
    final $$WorkExternalIdsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workExternalIds,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkExternalIdsTableAnnotationComposer(
            $db: $db,
            $table: $db.workExternalIds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workGenresRefs<T extends Object>(
    Expression<T> Function($$WorkGenresTableAnnotationComposer a) f,
  ) {
    final $$WorkGenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workGenres,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkGenresTableAnnotationComposer(
            $db: $db,
            $table: $db.workGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workAnimeRefs<T extends Object>(
    Expression<T> Function($$WorkAnimeTableAnnotationComposer a) f,
  ) {
    final $$WorkAnimeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workAnime,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkAnimeTableAnnotationComposer(
            $db: $db,
            $table: $db.workAnime,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chaptersRefs<T extends Object>(
    Expression<T> Function($$ChaptersTableAnnotationComposer a) f,
  ) {
    final $$ChaptersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChaptersTableAnnotationComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dubProjectsRefs<T extends Object>(
    Expression<T> Function($$DubProjectsTableAnnotationComposer a) f,
  ) {
    final $$DubProjectsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dubProjects,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DubProjectsTableAnnotationComposer(
            $db: $db,
            $table: $db.dubProjects,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchCorrectionsRefs<T extends Object>(
    Expression<T> Function($$MatchCorrectionsTableAnnotationComposer a) f,
  ) {
    final $$MatchCorrectionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchCorrections,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MatchCorrectionsTableAnnotationComposer(
            $db: $db,
            $table: $db.matchCorrections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> libraryEntriesRefs<T extends Object>(
    Expression<T> Function($$LibraryEntriesTableAnnotationComposer a) f,
  ) {
    final $$LibraryEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.libraryEntries,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LibraryEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.libraryEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> collectionEntriesRefs<T extends Object>(
    Expression<T> Function($$CollectionEntriesTableAnnotationComposer a) f,
  ) {
    final $$CollectionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionEntries,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.collectionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localMediaRefs<T extends Object>(
    Expression<T> Function($$LocalMediaTableAnnotationComposer a) f,
  ) {
    final $$LocalMediaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localMedia,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalMediaTableAnnotationComposer(
            $db: $db,
            $table: $db.localMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> downloadJobsRefs<T extends Object>(
    Expression<T> Function($$DownloadJobsTableAnnotationComposer a) f,
  ) {
    final $$DownloadJobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.downloadJobs,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DownloadJobsTableAnnotationComposer(
            $db: $db,
            $table: $db.downloadJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> readingSourcesRefs<T extends Object>(
    Expression<T> Function($$ReadingSourcesTableAnnotationComposer a) f,
  ) {
    final $$ReadingSourcesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingSources,
      getReferencedColumn: (t) => t.workId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ReadingSourcesTableAnnotationComposer(
            $db: $db,
            $table: $db.readingSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WorksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorksTable,
          Work,
          $$WorksTableFilterComposer,
          $$WorksTableOrderingComposer,
          $$WorksTableAnnotationComposer,
          $$WorksTableCreateCompanionBuilder,
          $$WorksTableUpdateCompanionBuilder,
          (Work, $$WorksTableReferences),
          Work,
          PrefetchHooks Function({
            bool workTitlesRefs,
            bool workExternalIdsRefs,
            bool workGenresRefs,
            bool workAnimeRefs,
            bool chaptersRefs,
            bool dubProjectsRefs,
            bool matchCorrectionsRefs,
            bool libraryEntriesRefs,
            bool collectionEntriesRefs,
            bool localMediaRefs,
            bool downloadJobsRefs,
            bool readingSourcesRefs,
          })
        > {
  $$WorksTableTableManager(_$AppDatabase db, $WorksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleRu = const Value.absent(),
                Value<String?> titleEn = const Value.absent(),
                Value<String?> titleOriginal = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> descriptionEn = const Value.absent(),
                Value<double?> score = const Value.absent(),
                Value<int?> chapters = const Value.absent(),
                Value<int?> popularityRank = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => WorksCompanion(
                id: id,
                title: title,
                titleRu: titleRu,
                titleEn: titleEn,
                titleOriginal: titleOriginal,
                kind: kind,
                status: status,
                year: year,
                author: author,
                artist: artist,
                coverUrl: coverUrl,
                description: description,
                descriptionEn: descriptionEn,
                score: score,
                chapters: chapters,
                popularityRank: popularityRank,
                source: source,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String?> titleRu = const Value.absent(),
                Value<String?> titleEn = const Value.absent(),
                Value<String?> titleOriginal = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> descriptionEn = const Value.absent(),
                Value<double?> score = const Value.absent(),
                Value<int?> chapters = const Value.absent(),
                Value<int?> popularityRank = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => WorksCompanion.insert(
                id: id,
                title: title,
                titleRu: titleRu,
                titleEn: titleEn,
                titleOriginal: titleOriginal,
                kind: kind,
                status: status,
                year: year,
                author: author,
                artist: artist,
                coverUrl: coverUrl,
                description: description,
                descriptionEn: descriptionEn,
                score: score,
                chapters: chapters,
                popularityRank: popularityRank,
                source: source,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$WorksTable, Work>(table), $$WorksTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                workTitlesRefs = false,
                workExternalIdsRefs = false,
                workGenresRefs = false,
                workAnimeRefs = false,
                chaptersRefs = false,
                dubProjectsRefs = false,
                matchCorrectionsRefs = false,
                libraryEntriesRefs = false,
                collectionEntriesRefs = false,
                localMediaRefs = false,
                downloadJobsRefs = false,
                readingSourcesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (workTitlesRefs) db.workTitles,
                    if (workExternalIdsRefs) db.workExternalIds,
                    if (workGenresRefs) db.workGenres,
                    if (workAnimeRefs) db.workAnime,
                    if (chaptersRefs) db.chapters,
                    if (dubProjectsRefs) db.dubProjects,
                    if (matchCorrectionsRefs) db.matchCorrections,
                    if (libraryEntriesRefs) db.libraryEntries,
                    if (collectionEntriesRefs) db.collectionEntries,
                    if (localMediaRefs) db.localMedia,
                    if (downloadJobsRefs) db.downloadJobs,
                    if (readingSourcesRefs) db.readingSources,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (workTitlesRefs)
                        await $_getPrefetchedDataByColumns<Work, $WorksTable, WorkTitle, $WorkTitlesTable>(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._workTitlesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).workTitlesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (workExternalIdsRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          WorkExternalId,
                          $WorkExternalIdsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._workExternalIdsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).workExternalIdsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (workGenresRefs)
                        await $_getPrefetchedDataByColumns<Work, $WorksTable, WorkGenre, $WorkGenresTable>(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._workGenresRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).workGenresRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (workAnimeRefs)
                        await $_getPrefetchedDataByColumns<Work, $WorksTable, WorkAnimeData, $WorkAnimeTable>(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._workAnimeRefsTable(db),
                          managerFromTypedResult: (p0) => $$WorksTableReferences(db, table, p0).workAnimeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (chaptersRefs)
                        await $_getPrefetchedDataByColumns<Work, $WorksTable, Chapter, $ChaptersTable>(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._chaptersRefsTable(db),
                          managerFromTypedResult: (p0) => $$WorksTableReferences(db, table, p0).chaptersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (dubProjectsRefs)
                        await $_getPrefetchedDataByColumns<Work, $WorksTable, DubProject, $DubProjectsTable>(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._dubProjectsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).dubProjectsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (matchCorrectionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          MatchCorrection,
                          $MatchCorrectionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._matchCorrectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).matchCorrectionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (libraryEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          LibraryEntry,
                          $LibraryEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._libraryEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).libraryEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (collectionEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          CollectionEntry,
                          $CollectionEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._collectionEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).collectionEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (localMediaRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          LocalMediaData,
                          $LocalMediaTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._localMediaRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).localMediaRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (downloadJobsRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          DownloadJob,
                          $DownloadJobsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._downloadJobsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).downloadJobsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                      if (readingSourcesRefs)
                        await $_getPrefetchedDataByColumns<
                          Work,
                          $WorksTable,
                          ReadingSource,
                          $ReadingSourcesTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorksTableReferences._readingSourcesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorksTableReferences(db, table, p0).readingSourcesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'work_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$WorksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorksTable,
      Work,
      $$WorksTableFilterComposer,
      $$WorksTableOrderingComposer,
      $$WorksTableAnnotationComposer,
      $$WorksTableCreateCompanionBuilder,
      $$WorksTableUpdateCompanionBuilder,
      (Work, $$WorksTableReferences),
      Work,
      PrefetchHooks Function({
        bool workTitlesRefs,
        bool workExternalIdsRefs,
        bool workGenresRefs,
        bool workAnimeRefs,
        bool chaptersRefs,
        bool dubProjectsRefs,
        bool matchCorrectionsRefs,
        bool libraryEntriesRefs,
        bool collectionEntriesRefs,
        bool localMediaRefs,
        bool downloadJobsRefs,
        bool readingSourcesRefs,
      })
    >;
typedef $$WorkTitlesTableCreateCompanionBuilder = WorkTitlesCompanion Function({
  Value<int> id,
  required int workId,
  required String value,
  required String norm,
  Value<String?> lang,
  Value<bool> byUser,
});
typedef $$WorkTitlesTableUpdateCompanionBuilder = WorkTitlesCompanion Function({
  Value<int> id,
  Value<int> workId,
  Value<String> value,
  Value<String> norm,
  Value<String?> lang,
  Value<bool> byUser,
});

final class $$WorkTitlesTableReferences extends BaseReferences<_$AppDatabase, $WorkTitlesTable, WorkTitle> {
  $$WorkTitlesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('work_titles__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WorkTitlesTableFilterComposer extends Composer<_$AppDatabase, $WorkTitlesTable> {
  $$WorkTitlesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get norm =>
      $composableBuilder(column: $table.norm, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get byUser =>
      $composableBuilder(column: $table.byUser, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkTitlesTableOrderingComposer extends Composer<_$AppDatabase, $WorkTitlesTable> {
  $$WorkTitlesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get norm =>
      $composableBuilder(column: $table.norm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get byUser =>
      $composableBuilder(column: $table.byUser, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkTitlesTableAnnotationComposer extends Composer<_$AppDatabase, $WorkTitlesTable> {
  $$WorkTitlesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get norm => $composableBuilder(column: $table.norm, builder: (column) => column);

  GeneratedColumn<String> get lang => $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<bool> get byUser => $composableBuilder(column: $table.byUser, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkTitlesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkTitlesTable,
          WorkTitle,
          $$WorkTitlesTableFilterComposer,
          $$WorkTitlesTableOrderingComposer,
          $$WorkTitlesTableAnnotationComposer,
          $$WorkTitlesTableCreateCompanionBuilder,
          $$WorkTitlesTableUpdateCompanionBuilder,
          (WorkTitle, $$WorkTitlesTableReferences),
          WorkTitle,
          PrefetchHooks Function({bool workId})
        > {
  $$WorkTitlesTableTableManager(_$AppDatabase db, $WorkTitlesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkTitlesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkTitlesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkTitlesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> workId = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<String> norm = const Value.absent(),
                Value<String?> lang = const Value.absent(),
                Value<bool> byUser = const Value.absent(),
              }) => WorkTitlesCompanion(
                id: id,
                workId: workId,
                value: value,
                norm: norm,
                lang: lang,
                byUser: byUser,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int workId,
                required String value,
                required String norm,
                Value<String?> lang = const Value.absent(),
                Value<bool> byUser = const Value.absent(),
              }) => WorkTitlesCompanion.insert(
                id: id,
                workId: workId,
                value: value,
                norm: norm,
                lang: lang,
                byUser: byUser,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkTitlesTable, WorkTitle>(table),
                  $$WorkTitlesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$WorkTitlesTableReferences._workIdTable(db),
                        referencedColumn: $$WorkTitlesTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WorkTitlesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkTitlesTable,
      WorkTitle,
      $$WorkTitlesTableFilterComposer,
      $$WorkTitlesTableOrderingComposer,
      $$WorkTitlesTableAnnotationComposer,
      $$WorkTitlesTableCreateCompanionBuilder,
      $$WorkTitlesTableUpdateCompanionBuilder,
      (WorkTitle, $$WorkTitlesTableReferences),
      WorkTitle,
      PrefetchHooks Function({bool workId})
    >;
typedef $$WorkExternalIdsTableCreateCompanionBuilder = WorkExternalIdsCompanion Function({
  required String source,
  required String externalId,
  required int workId,
  Value<int> rowid,
});
typedef $$WorkExternalIdsTableUpdateCompanionBuilder = WorkExternalIdsCompanion Function({
  Value<String> source,
  Value<String> externalId,
  Value<int> workId,
  Value<int> rowid,
});

final class $$WorkExternalIdsTableReferences
    extends BaseReferences<_$AppDatabase, $WorkExternalIdsTable, WorkExternalId> {
  $$WorkExternalIdsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('work_external_ids__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WorkExternalIdsTableFilterComposer extends Composer<_$AppDatabase, $WorkExternalIdsTable> {
  $$WorkExternalIdsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkExternalIdsTableOrderingComposer extends Composer<_$AppDatabase, $WorkExternalIdsTable> {
  $$WorkExternalIdsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkExternalIdsTableAnnotationComposer extends Composer<_$AppDatabase, $WorkExternalIdsTable> {
  $$WorkExternalIdsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get externalId =>
      $composableBuilder(column: $table.externalId, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkExternalIdsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkExternalIdsTable,
          WorkExternalId,
          $$WorkExternalIdsTableFilterComposer,
          $$WorkExternalIdsTableOrderingComposer,
          $$WorkExternalIdsTableAnnotationComposer,
          $$WorkExternalIdsTableCreateCompanionBuilder,
          $$WorkExternalIdsTableUpdateCompanionBuilder,
          (WorkExternalId, $$WorkExternalIdsTableReferences),
          WorkExternalId,
          PrefetchHooks Function({bool workId})
        > {
  $$WorkExternalIdsTableTableManager(_$AppDatabase db, $WorkExternalIdsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkExternalIdsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkExternalIdsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkExternalIdsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> source = const Value.absent(),
                Value<String> externalId = const Value.absent(),
                Value<int> workId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkExternalIdsCompanion(
                source: source,
                externalId: externalId,
                workId: workId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String source,
                required String externalId,
                required int workId,
                Value<int> rowid = const Value.absent(),
              }) => WorkExternalIdsCompanion.insert(
                source: source,
                externalId: externalId,
                workId: workId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkExternalIdsTable, WorkExternalId>(table),
                  $$WorkExternalIdsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$WorkExternalIdsTableReferences._workIdTable(db),
                        referencedColumn: $$WorkExternalIdsTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WorkExternalIdsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkExternalIdsTable,
      WorkExternalId,
      $$WorkExternalIdsTableFilterComposer,
      $$WorkExternalIdsTableOrderingComposer,
      $$WorkExternalIdsTableAnnotationComposer,
      $$WorkExternalIdsTableCreateCompanionBuilder,
      $$WorkExternalIdsTableUpdateCompanionBuilder,
      (WorkExternalId, $$WorkExternalIdsTableReferences),
      WorkExternalId,
      PrefetchHooks Function({bool workId})
    >;
typedef $$GenresTableCreateCompanionBuilder = GenresCompanion Function({
  Value<int> id,
  required String name,
  Value<String> kind,
  Value<String?> shikimoriId,
});
typedef $$GenresTableUpdateCompanionBuilder = GenresCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> kind,
  Value<String?> shikimoriId,
});

final class $$GenresTableReferences extends BaseReferences<_$AppDatabase, $GenresTable, Genre> {
  $$GenresTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WorkGenresTable, List<WorkGenre>> _workGenresRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.workGenres, aliasName: 'genres__id__work_genres__genre_id');

  $$WorkGenresTableProcessedTableManager get workGenresRefs {
    final manager = $$WorkGenresTableTableManager(
      $_db,
      $_db.workGenres,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_workGenresRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$GenresTableFilterComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shikimoriId =>
      $composableBuilder(column: $table.shikimoriId, builder: (column) => ColumnFilters(column));

  Expression<bool> workGenresRefs(Expression<bool> Function($$WorkGenresTableFilterComposer f) f) {
    final $$WorkGenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workGenres,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkGenresTableFilterComposer(
            $db: $db,
            $table: $db.workGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableOrderingComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shikimoriId =>
      $composableBuilder(column: $table.shikimoriId, builder: (column) => ColumnOrderings(column));
}

class $$GenresTableAnnotationComposer extends Composer<_$AppDatabase, $GenresTable> {
  $$GenresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get shikimoriId =>
      $composableBuilder(column: $table.shikimoriId, builder: (column) => column);

  Expression<T> workGenresRefs<T extends Object>(
    Expression<T> Function($$WorkGenresTableAnnotationComposer a) f,
  ) {
    final $$WorkGenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workGenres,
      getReferencedColumn: (t) => t.genreId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkGenresTableAnnotationComposer(
            $db: $db,
            $table: $db.workGenres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GenresTable,
          Genre,
          $$GenresTableFilterComposer,
          $$GenresTableOrderingComposer,
          $$GenresTableAnnotationComposer,
          $$GenresTableCreateCompanionBuilder,
          $$GenresTableUpdateCompanionBuilder,
          (Genre, $$GenresTableReferences),
          Genre,
          PrefetchHooks Function({bool workGenresRefs})
        > {
  $$GenresTableTableManager(_$AppDatabase db, $GenresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$GenresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$GenresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$GenresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String?> shikimoriId = const Value.absent(),
          }) => GenresCompanion(id: id, name: name, kind: kind, shikimoriId: shikimoriId),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> kind = const Value.absent(),
            Value<String?> shikimoriId = const Value.absent(),
          }) => GenresCompanion.insert(id: id, name: name, kind: kind, shikimoriId: shikimoriId),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$GenresTable, Genre>(table), $$GenresTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({workGenresRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (workGenresRefs) db.workGenres],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (workGenresRefs)
                    await $_getPrefetchedDataByColumns<Genre, $GenresTable, WorkGenre, $WorkGenresTable>(
                      currentTable: table,
                      referencedTable: $$GenresTableReferences._workGenresRefsTable(db),
                      managerFromTypedResult: (p0) => $$GenresTableReferences(db, table, p0).workGenresRefs,
                      currentColumn: 'id',
                      referencedColumn: 'genre_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$GenresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GenresTable,
      Genre,
      $$GenresTableFilterComposer,
      $$GenresTableOrderingComposer,
      $$GenresTableAnnotationComposer,
      $$GenresTableCreateCompanionBuilder,
      $$GenresTableUpdateCompanionBuilder,
      (Genre, $$GenresTableReferences),
      Genre,
      PrefetchHooks Function({bool workGenresRefs})
    >;
typedef $$WorkGenresTableCreateCompanionBuilder = WorkGenresCompanion Function({
  required int workId,
  required int genreId,
  Value<int> rowid,
});
typedef $$WorkGenresTableUpdateCompanionBuilder = WorkGenresCompanion Function({
  Value<int> workId,
  Value<int> genreId,
  Value<int> rowid,
});

final class $$WorkGenresTableReferences extends BaseReferences<_$AppDatabase, $WorkGenresTable, WorkGenre> {
  $$WorkGenresTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('work_genres__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $GenresTable _genreIdTable(_$AppDatabase db) =>
      db.genres.createAlias('work_genres__genre_id__genres__id');

  $$GenresTableProcessedTableManager get genreId {
    final $_column = $_itemColumn<int>('genre_id')!;

    final manager = $$GenresTableTableManager($_db, $_db.genres).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WorkGenresTableFilterComposer extends Composer<_$AppDatabase, $WorkGenresTable> {
  $$WorkGenresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkGenresTableOrderingComposer extends Composer<_$AppDatabase, $WorkGenresTable> {
  $$WorkGenresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkGenresTableAnnotationComposer extends Composer<_$AppDatabase, $WorkGenresTable> {
  $$WorkGenresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkGenresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkGenresTable,
          WorkGenre,
          $$WorkGenresTableFilterComposer,
          $$WorkGenresTableOrderingComposer,
          $$WorkGenresTableAnnotationComposer,
          $$WorkGenresTableCreateCompanionBuilder,
          $$WorkGenresTableUpdateCompanionBuilder,
          (WorkGenre, $$WorkGenresTableReferences),
          WorkGenre,
          PrefetchHooks Function({bool workId, bool genreId})
        > {
  $$WorkGenresTableTableManager(_$AppDatabase db, $WorkGenresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkGenresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkGenresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkGenresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> workId = const Value.absent(),
            Value<int> genreId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => WorkGenresCompanion(workId: workId, genreId: genreId, rowid: rowid),
          createCompanionCallback: ({
            required int workId,
            required int genreId,
            Value<int> rowid = const Value.absent(),
          }) => WorkGenresCompanion.insert(workId: workId, genreId: genreId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkGenresTable, WorkGenre>(table),
                  $$WorkGenresTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false, genreId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$WorkGenresTableReferences._workIdTable(db),
                        referencedColumn: $$WorkGenresTableReferences._workIdTable(db).id,
                      ) as T;
                    }
                    if (genreId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.genreId,
                        referencedTable: $$WorkGenresTableReferences._genreIdTable(db),
                        referencedColumn: $$WorkGenresTableReferences._genreIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WorkGenresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkGenresTable,
      WorkGenre,
      $$WorkGenresTableFilterComposer,
      $$WorkGenresTableOrderingComposer,
      $$WorkGenresTableAnnotationComposer,
      $$WorkGenresTableCreateCompanionBuilder,
      $$WorkGenresTableUpdateCompanionBuilder,
      (WorkGenre, $$WorkGenresTableReferences),
      WorkGenre,
      PrefetchHooks Function({bool workId, bool genreId})
    >;
typedef $$WorkAnimeTableCreateCompanionBuilder = WorkAnimeCompanion Function({
  required int workId,
  required String animeId,
  required String title,
  Value<String?> titleEn,
  Value<String?> kind,
  Value<String?> status,
  Value<int?> episodes,
  Value<int?> episodesAired,
  Value<DateTime?> nextEpisodeAt,
  Value<int?> year,
  Value<String?> coverUrl,
  Value<int> rowid,
});
typedef $$WorkAnimeTableUpdateCompanionBuilder = WorkAnimeCompanion Function({
  Value<int> workId,
  Value<String> animeId,
  Value<String> title,
  Value<String?> titleEn,
  Value<String?> kind,
  Value<String?> status,
  Value<int?> episodes,
  Value<int?> episodesAired,
  Value<DateTime?> nextEpisodeAt,
  Value<int?> year,
  Value<String?> coverUrl,
  Value<int> rowid,
});

final class $$WorkAnimeTableReferences extends BaseReferences<_$AppDatabase, $WorkAnimeTable, WorkAnimeData> {
  $$WorkAnimeTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) => db.works.createAlias('work_anime__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WorkAnimeTableFilterComposer extends Composer<_$AppDatabase, $WorkAnimeTable> {
  $$WorkAnimeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get episodes =>
      $composableBuilder(column: $table.episodes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get episodesAired =>
      $composableBuilder(column: $table.episodesAired, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get nextEpisodeAt =>
      $composableBuilder(column: $table.nextEpisodeAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkAnimeTableOrderingComposer extends Composer<_$AppDatabase, $WorkAnimeTable> {
  $$WorkAnimeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get episodes =>
      $composableBuilder(column: $table.episodes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get episodesAired =>
      $composableBuilder(column: $table.episodesAired, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get nextEpisodeAt =>
      $composableBuilder(column: $table.nextEpisodeAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkAnimeTableAnnotationComposer extends Composer<_$AppDatabase, $WorkAnimeTable> {
  $$WorkAnimeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get episodes =>
      $composableBuilder(column: $table.episodes, builder: (column) => column);

  GeneratedColumn<int> get episodesAired =>
      $composableBuilder(column: $table.episodesAired, builder: (column) => column);

  GeneratedColumn<DateTime> get nextEpisodeAt =>
      $composableBuilder(column: $table.nextEpisodeAt, builder: (column) => column);

  GeneratedColumn<int> get year => $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkAnimeTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkAnimeTable,
          WorkAnimeData,
          $$WorkAnimeTableFilterComposer,
          $$WorkAnimeTableOrderingComposer,
          $$WorkAnimeTableAnnotationComposer,
          $$WorkAnimeTableCreateCompanionBuilder,
          $$WorkAnimeTableUpdateCompanionBuilder,
          (WorkAnimeData, $$WorkAnimeTableReferences),
          WorkAnimeData,
          PrefetchHooks Function({bool workId})
        > {
  $$WorkAnimeTableTableManager(_$AppDatabase db, $WorkAnimeTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkAnimeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkAnimeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkAnimeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> workId = const Value.absent(),
                Value<String> animeId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleEn = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> episodes = const Value.absent(),
                Value<int?> episodesAired = const Value.absent(),
                Value<DateTime?> nextEpisodeAt = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkAnimeCompanion(
                workId: workId,
                animeId: animeId,
                title: title,
                titleEn: titleEn,
                kind: kind,
                status: status,
                episodes: episodes,
                episodesAired: episodesAired,
                nextEpisodeAt: nextEpisodeAt,
                year: year,
                coverUrl: coverUrl,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int workId,
                required String animeId,
                required String title,
                Value<String?> titleEn = const Value.absent(),
                Value<String?> kind = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> episodes = const Value.absent(),
                Value<int?> episodesAired = const Value.absent(),
                Value<DateTime?> nextEpisodeAt = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkAnimeCompanion.insert(
                workId: workId,
                animeId: animeId,
                title: title,
                titleEn: titleEn,
                kind: kind,
                status: status,
                episodes: episodes,
                episodesAired: episodesAired,
                nextEpisodeAt: nextEpisodeAt,
                year: year,
                coverUrl: coverUrl,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkAnimeTable, WorkAnimeData>(table),
                  $$WorkAnimeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$WorkAnimeTableReferences._workIdTable(db),
                        referencedColumn: $$WorkAnimeTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WorkAnimeTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkAnimeTable,
      WorkAnimeData,
      $$WorkAnimeTableFilterComposer,
      $$WorkAnimeTableOrderingComposer,
      $$WorkAnimeTableAnnotationComposer,
      $$WorkAnimeTableCreateCompanionBuilder,
      $$WorkAnimeTableUpdateCompanionBuilder,
      (WorkAnimeData, $$WorkAnimeTableReferences),
      WorkAnimeData,
      PrefetchHooks Function({bool workId})
    >;
typedef $$AnimeVideosTableCreateCompanionBuilder = AnimeVideosCompanion Function({
  required String animeId,
  required String videoId,
  required String title,
  Value<DateTime> addedAt,
  Value<int> rowid,
});
typedef $$AnimeVideosTableUpdateCompanionBuilder = AnimeVideosCompanion Function({
  Value<String> animeId,
  Value<String> videoId,
  Value<String> title,
  Value<DateTime> addedAt,
  Value<int> rowid,
});

class $$AnimeVideosTableFilterComposer extends Composer<_$AppDatabase, $AnimeVideosTable> {
  $$AnimeVideosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get videoId =>
      $composableBuilder(column: $table.videoId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));
}

class $$AnimeVideosTableOrderingComposer extends Composer<_$AppDatabase, $AnimeVideosTable> {
  $$AnimeVideosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get videoId =>
      $composableBuilder(column: $table.videoId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));
}

class $$AnimeVideosTableAnnotationComposer extends Composer<_$AppDatabase, $AnimeVideosTable> {
  $$AnimeVideosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => column);

  GeneratedColumn<String> get videoId =>
      $composableBuilder(column: $table.videoId, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$AnimeVideosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnimeVideosTable,
          AnimeVideo,
          $$AnimeVideosTableFilterComposer,
          $$AnimeVideosTableOrderingComposer,
          $$AnimeVideosTableAnnotationComposer,
          $$AnimeVideosTableCreateCompanionBuilder,
          $$AnimeVideosTableUpdateCompanionBuilder,
          (AnimeVideo, BaseReferences<_$AppDatabase, $AnimeVideosTable, AnimeVideo>),
          AnimeVideo,
          PrefetchHooks Function()
        > {
  $$AnimeVideosTableTableManager(_$AppDatabase db, $AnimeVideosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AnimeVideosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AnimeVideosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AnimeVideosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> animeId = const Value.absent(),
                Value<String> videoId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeVideosCompanion(
                animeId: animeId,
                videoId: videoId,
                title: title,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String animeId,
                required String videoId,
                required String title,
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeVideosCompanion.insert(
                animeId: animeId,
                videoId: videoId,
                title: title,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnimeVideosTable, AnimeVideo>(table),
                  BaseReferences<_$AppDatabase, $AnimeVideosTable, AnimeVideo>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnimeVideosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnimeVideosTable,
      AnimeVideo,
      $$AnimeVideosTableFilterComposer,
      $$AnimeVideosTableOrderingComposer,
      $$AnimeVideosTableAnnotationComposer,
      $$AnimeVideosTableCreateCompanionBuilder,
      $$AnimeVideosTableUpdateCompanionBuilder,
      (AnimeVideo, BaseReferences<_$AppDatabase, $AnimeVideosTable, AnimeVideo>),
      AnimeVideo,
      PrefetchHooks Function()
    >;
typedef $$WebPlacesTableCreateCompanionBuilder = WebPlacesCompanion Function({
  required String key,
  required String url,
  required String title,
  required String query,
  required String source,
  Value<String?> imageUrl,
  Value<String?> animeId,
  Value<int?> workId,
  Value<int> rowid,
});
typedef $$WebPlacesTableUpdateCompanionBuilder = WebPlacesCompanion Function({
  Value<String> key,
  Value<String> url,
  Value<String> title,
  Value<String> query,
  Value<String> source,
  Value<String?> imageUrl,
  Value<String?> animeId,
  Value<int?> workId,
  Value<int> rowid,
});

class $$WebPlacesTableFilterComposer extends Composer<_$AppDatabase, $WebPlacesTable> {
  $$WebPlacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workId =>
      $composableBuilder(column: $table.workId, builder: (column) => ColumnFilters(column));
}

class $$WebPlacesTableOrderingComposer extends Composer<_$AppDatabase, $WebPlacesTable> {
  $$WebPlacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workId =>
      $composableBuilder(column: $table.workId, builder: (column) => ColumnOrderings(column));
}

class $$WebPlacesTableAnnotationComposer extends Composer<_$AppDatabase, $WebPlacesTable> {
  $$WebPlacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get url => $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get query => $composableBuilder(column: $table.query, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => column);

  GeneratedColumn<int> get workId => $composableBuilder(column: $table.workId, builder: (column) => column);
}

class $$WebPlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WebPlacesTable,
          WebPlace,
          $$WebPlacesTableFilterComposer,
          $$WebPlacesTableOrderingComposer,
          $$WebPlacesTableAnnotationComposer,
          $$WebPlacesTableCreateCompanionBuilder,
          $$WebPlacesTableUpdateCompanionBuilder,
          (WebPlace, BaseReferences<_$AppDatabase, $WebPlacesTable, WebPlace>),
          WebPlace,
          PrefetchHooks Function()
        > {
  $$WebPlacesTableTableManager(_$AppDatabase db, $WebPlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WebPlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WebPlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WebPlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> animeId = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WebPlacesCompanion(
                key: key,
                url: url,
                title: title,
                query: query,
                source: source,
                imageUrl: imageUrl,
                animeId: animeId,
                workId: workId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String url,
                required String title,
                required String query,
                required String source,
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> animeId = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WebPlacesCompanion.insert(
                key: key,
                url: url,
                title: title,
                query: query,
                source: source,
                imageUrl: imageUrl,
                animeId: animeId,
                workId: workId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WebPlacesTable, WebPlace>(table),
                  BaseReferences<_$AppDatabase, $WebPlacesTable, WebPlace>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WebPlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WebPlacesTable,
      WebPlace,
      $$WebPlacesTableFilterComposer,
      $$WebPlacesTableOrderingComposer,
      $$WebPlacesTableAnnotationComposer,
      $$WebPlacesTableCreateCompanionBuilder,
      $$WebPlacesTableUpdateCompanionBuilder,
      (WebPlace, BaseReferences<_$AppDatabase, $WebPlacesTable, WebPlace>),
      WebPlace,
      PrefetchHooks Function()
    >;
typedef $$ChaptersTableCreateCompanionBuilder = ChaptersCompanion Function({
  required String id,
  required int workId,
  required String source,
  required String language,
  Value<String?> number,
  Value<double> sort,
  Value<String?> volume,
  Value<String?> title,
  Value<String?> team,
  Value<int> pages,
  Value<String?> externalUrl,
  Value<DateTime?> publishedAt,
  Value<String?> localDir,
  Value<int> rowid,
});
typedef $$ChaptersTableUpdateCompanionBuilder = ChaptersCompanion Function({
  Value<String> id,
  Value<int> workId,
  Value<String> source,
  Value<String> language,
  Value<String?> number,
  Value<double> sort,
  Value<String?> volume,
  Value<String?> title,
  Value<String?> team,
  Value<int> pages,
  Value<String?> externalUrl,
  Value<DateTime?> publishedAt,
  Value<String?> localDir,
  Value<int> rowid,
});

final class $$ChaptersTableReferences extends BaseReferences<_$AppDatabase, $ChaptersTable, Chapter> {
  $$ChaptersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) => db.works.createAlias('chapters__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ChaptersTableFilterComposer extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get team =>
      $composableBuilder(column: $table.team, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalUrl =>
      $composableBuilder(column: $table.externalUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localDir =>
      $composableBuilder(column: $table.localDir, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableOrderingComposer extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get team =>
      $composableBuilder(column: $table.team, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalUrl =>
      $composableBuilder(column: $table.externalUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localDir =>
      $composableBuilder(column: $table.localDir, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableAnnotationComposer extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<double> get sort => $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<String> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get team => $composableBuilder(column: $table.team, builder: (column) => column);

  GeneratedColumn<int> get pages => $composableBuilder(column: $table.pages, builder: (column) => column);

  GeneratedColumn<String> get externalUrl =>
      $composableBuilder(column: $table.externalUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => column);

  GeneratedColumn<String> get localDir =>
      $composableBuilder(column: $table.localDir, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChaptersTable,
          Chapter,
          $$ChaptersTableFilterComposer,
          $$ChaptersTableOrderingComposer,
          $$ChaptersTableAnnotationComposer,
          $$ChaptersTableCreateCompanionBuilder,
          $$ChaptersTableUpdateCompanionBuilder,
          (Chapter, $$ChaptersTableReferences),
          Chapter,
          PrefetchHooks Function({bool workId})
        > {
  $$ChaptersTableTableManager(_$AppDatabase db, $ChaptersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> workId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String?> number = const Value.absent(),
                Value<double> sort = const Value.absent(),
                Value<String?> volume = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<int> pages = const Value.absent(),
                Value<String?> externalUrl = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<String?> localDir = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion(
                id: id,
                workId: workId,
                source: source,
                language: language,
                number: number,
                sort: sort,
                volume: volume,
                title: title,
                team: team,
                pages: pages,
                externalUrl: externalUrl,
                publishedAt: publishedAt,
                localDir: localDir,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int workId,
                required String source,
                required String language,
                Value<String?> number = const Value.absent(),
                Value<double> sort = const Value.absent(),
                Value<String?> volume = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<int> pages = const Value.absent(),
                Value<String?> externalUrl = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<String?> localDir = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion.insert(
                id: id,
                workId: workId,
                source: source,
                language: language,
                number: number,
                sort: sort,
                volume: volume,
                title: title,
                team: team,
                pages: pages,
                externalUrl: externalUrl,
                publishedAt: publishedAt,
                localDir: localDir,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (e.readTable<$ChaptersTable, Chapter>(table), $$ChaptersTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$ChaptersTableReferences._workIdTable(db),
                        referencedColumn: $$ChaptersTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChaptersTable,
      Chapter,
      $$ChaptersTableFilterComposer,
      $$ChaptersTableOrderingComposer,
      $$ChaptersTableAnnotationComposer,
      $$ChaptersTableCreateCompanionBuilder,
      $$ChaptersTableUpdateCompanionBuilder,
      (Chapter, $$ChaptersTableReferences),
      Chapter,
      PrefetchHooks Function({bool workId})
    >;
typedef $$ChapterProgressTableCreateCompanionBuilder = ChapterProgressCompanion Function({
  required String chapterId,
  required int workId,
  required int page,
  Value<double> part,
  required int pageCount,
  Value<bool> finished,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$ChapterProgressTableUpdateCompanionBuilder = ChapterProgressCompanion Function({
  Value<String> chapterId,
  Value<int> workId,
  Value<int> page,
  Value<double> part,
  Value<int> pageCount,
  Value<bool> finished,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ChapterProgressTableFilterComposer extends Composer<_$AppDatabase, $ChapterProgressTable> {
  $$ChapterProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workId =>
      $composableBuilder(column: $table.workId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ChapterProgressTableOrderingComposer extends Composer<_$AppDatabase, $ChapterProgressTable> {
  $$ChapterProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workId =>
      $composableBuilder(column: $table.workId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ChapterProgressTableAnnotationComposer extends Composer<_$AppDatabase, $ChapterProgressTable> {
  $$ChapterProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => column);

  GeneratedColumn<int> get workId => $composableBuilder(column: $table.workId, builder: (column) => column);

  GeneratedColumn<int> get page => $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<double> get part => $composableBuilder(column: $table.part, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ChapterProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChapterProgressTable,
          ChapterProgressData,
          $$ChapterProgressTableFilterComposer,
          $$ChapterProgressTableOrderingComposer,
          $$ChapterProgressTableAnnotationComposer,
          $$ChapterProgressTableCreateCompanionBuilder,
          $$ChapterProgressTableUpdateCompanionBuilder,
          (ChapterProgressData, BaseReferences<_$AppDatabase, $ChapterProgressTable, ChapterProgressData>),
          ChapterProgressData,
          PrefetchHooks Function()
        > {
  $$ChapterProgressTableTableManager(_$AppDatabase db, $ChapterProgressTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChapterProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChapterProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ChapterProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chapterId = const Value.absent(),
                Value<int> workId = const Value.absent(),
                Value<int> page = const Value.absent(),
                Value<double> part = const Value.absent(),
                Value<int> pageCount = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChapterProgressCompanion(
                chapterId: chapterId,
                workId: workId,
                page: page,
                part: part,
                pageCount: pageCount,
                finished: finished,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chapterId,
                required int workId,
                required int page,
                Value<double> part = const Value.absent(),
                required int pageCount,
                Value<bool> finished = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChapterProgressCompanion.insert(
                chapterId: chapterId,
                workId: workId,
                page: page,
                part: part,
                pageCount: pageCount,
                finished: finished,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChapterProgressTable, ChapterProgressData>(table),
                  BaseReferences<_$AppDatabase, $ChapterProgressTable, ChapterProgressData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChapterProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChapterProgressTable,
      ChapterProgressData,
      $$ChapterProgressTableFilterComposer,
      $$ChapterProgressTableOrderingComposer,
      $$ChapterProgressTableAnnotationComposer,
      $$ChapterProgressTableCreateCompanionBuilder,
      $$ChapterProgressTableUpdateCompanionBuilder,
      (ChapterProgressData, BaseReferences<_$AppDatabase, $ChapterProgressTable, ChapterProgressData>),
      ChapterProgressData,
      PrefetchHooks Function()
    >;
typedef $$BookmarksTableCreateCompanionBuilder = BookmarksCompanion Function({
  Value<int> id,
  required String kind,
  required String target,
  required String title,
  Value<String> folder,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$BookmarksTableUpdateCompanionBuilder = BookmarksCompanion Function({
  Value<int> id,
  Value<String> kind,
  Value<String> target,
  Value<String> title,
  Value<String> folder,
  Value<String?> note,
  Value<DateTime> createdAt,
});

class $$BookmarksTableFilterComposer extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$BookmarksTableOrderingComposer extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$BookmarksTableAnnotationComposer extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookmarksTable,
          Bookmark,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (Bookmark, BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark>),
          Bookmark,
          PrefetchHooks Function()
        > {
  $$BookmarksTableTableManager(_$AppDatabase db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion(
                id: id,
                kind: kind,
                target: target,
                title: title,
                folder: folder,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String target,
                required String title,
                Value<String> folder = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion.insert(
                id: id,
                kind: kind,
                target: target,
                title: title,
                folder: folder,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BookmarksTable, Bookmark>(table),
                  BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookmarksTable,
      Bookmark,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (Bookmark, BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark>),
      Bookmark,
      PrefetchHooks Function()
    >;
typedef $$WebHistoryTableCreateCompanionBuilder = WebHistoryCompanion Function({
  required String url,
  required String title,
  Value<DateTime> visitedAt,
  Value<int> rowid,
});
typedef $$WebHistoryTableUpdateCompanionBuilder = WebHistoryCompanion Function({
  Value<String> url,
  Value<String> title,
  Value<DateTime> visitedAt,
  Value<int> rowid,
});

class $$WebHistoryTableFilterComposer extends Composer<_$AppDatabase, $WebHistoryTable> {
  $$WebHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => ColumnFilters(column));
}

class $$WebHistoryTableOrderingComposer extends Composer<_$AppDatabase, $WebHistoryTable> {
  $$WebHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => ColumnOrderings(column));
}

class $$WebHistoryTableAnnotationComposer extends Composer<_$AppDatabase, $WebHistoryTable> {
  $$WebHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url => $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);
}

class $$WebHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WebHistoryTable,
          WebHistoryData,
          $$WebHistoryTableFilterComposer,
          $$WebHistoryTableOrderingComposer,
          $$WebHistoryTableAnnotationComposer,
          $$WebHistoryTableCreateCompanionBuilder,
          $$WebHistoryTableUpdateCompanionBuilder,
          (WebHistoryData, BaseReferences<_$AppDatabase, $WebHistoryTable, WebHistoryData>),
          WebHistoryData,
          PrefetchHooks Function()
        > {
  $$WebHistoryTableTableManager(_$AppDatabase db, $WebHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WebHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WebHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WebHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> url = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<DateTime> visitedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => WebHistoryCompanion(url: url, title: title, visitedAt: visitedAt, rowid: rowid),
          createCompanionCallback: ({
            required String url,
            required String title,
            Value<DateTime> visitedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => WebHistoryCompanion.insert(url: url, title: title, visitedAt: visitedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WebHistoryTable, WebHistoryData>(table),
                  BaseReferences<_$AppDatabase, $WebHistoryTable, WebHistoryData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WebHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WebHistoryTable,
      WebHistoryData,
      $$WebHistoryTableFilterComposer,
      $$WebHistoryTableOrderingComposer,
      $$WebHistoryTableAnnotationComposer,
      $$WebHistoryTableCreateCompanionBuilder,
      $$WebHistoryTableUpdateCompanionBuilder,
      (WebHistoryData, BaseReferences<_$AppDatabase, $WebHistoryTable, WebHistoryData>),
      WebHistoryData,
      PrefetchHooks Function()
    >;
typedef $$DubProjectsTableCreateCompanionBuilder = DubProjectsCompanion Function({
  Value<int> id,
  required String title,
  required String language,
  Value<int?> workId,
  Value<String> data,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$DubProjectsTableUpdateCompanionBuilder = DubProjectsCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String> language,
  Value<int?> workId,
  Value<String> data,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$DubProjectsTableReferences
    extends BaseReferences<_$AppDatabase, $DubProjectsTable, DubProject> {
  $$DubProjectsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('dub_projects__work_id__works__id');

  $$WorksTableProcessedTableManager? get workId {
    final $_column = $_itemColumn<int>('work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DubProjectsTableFilterComposer extends Composer<_$AppDatabase, $DubProjectsTable> {
  $$DubProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DubProjectsTableOrderingComposer extends Composer<_$AppDatabase, $DubProjectsTable> {
  $$DubProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DubProjectsTableAnnotationComposer extends Composer<_$AppDatabase, $DubProjectsTable> {
  $$DubProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get data => $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DubProjectsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DubProjectsTable,
          DubProject,
          $$DubProjectsTableFilterComposer,
          $$DubProjectsTableOrderingComposer,
          $$DubProjectsTableAnnotationComposer,
          $$DubProjectsTableCreateCompanionBuilder,
          $$DubProjectsTableUpdateCompanionBuilder,
          (DubProject, $$DubProjectsTableReferences),
          DubProject,
          PrefetchHooks Function({bool workId})
        > {
  $$DubProjectsTableTableManager(_$AppDatabase db, $DubProjectsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DubProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DubProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DubProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DubProjectsCompanion(
                id: id,
                title: title,
                language: language,
                workId: workId,
                data: data,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required String language,
                Value<int?> workId = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DubProjectsCompanion.insert(
                id: id,
                title: title,
                language: language,
                workId: workId,
                data: data,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DubProjectsTable, DubProject>(table),
                  $$DubProjectsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$DubProjectsTableReferences._workIdTable(db),
                        referencedColumn: $$DubProjectsTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DubProjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DubProjectsTable,
      DubProject,
      $$DubProjectsTableFilterComposer,
      $$DubProjectsTableOrderingComposer,
      $$DubProjectsTableAnnotationComposer,
      $$DubProjectsTableCreateCompanionBuilder,
      $$DubProjectsTableUpdateCompanionBuilder,
      (DubProject, $$DubProjectsTableReferences),
      DubProject,
      PrefetchHooks Function({bool workId})
    >;
typedef $$ChannelsTableCreateCompanionBuilder = ChannelsCompanion Function({
  required String id,
  required String title,
  Value<String?> handle,
  Value<String?> avatarUrl,
  Value<String?> description,
  Value<String> language,
  Value<String> state,
  Value<String?> contentType,
  Value<double?> dubScore,
  Value<bool> favorite,
  Value<bool> notify,
  Value<String?> uploadsPlaylist,
  Value<int?> subscriberCount,
  Value<DateTime?> lastVideoAt,
  Value<DateTime?> checkedAt,
  Value<String?> lastError,
  Value<String?> backfillToken,
  Value<DateTime> addedAt,
  Value<int> rowid,
});
typedef $$ChannelsTableUpdateCompanionBuilder = ChannelsCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String?> handle,
  Value<String?> avatarUrl,
  Value<String?> description,
  Value<String> language,
  Value<String> state,
  Value<String?> contentType,
  Value<double?> dubScore,
  Value<bool> favorite,
  Value<bool> notify,
  Value<String?> uploadsPlaylist,
  Value<int?> subscriberCount,
  Value<DateTime?> lastVideoAt,
  Value<DateTime?> checkedAt,
  Value<String?> lastError,
  Value<String?> backfillToken,
  Value<DateTime> addedAt,
  Value<int> rowid,
});

final class $$ChannelsTableReferences extends BaseReferences<_$AppDatabase, $ChannelsTable, Channel> {
  $$ChannelsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VideosTable, List<Video>> _videosRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.videos, aliasName: 'channels__id__videos__channel_id');

  $$VideosTableProcessedTableManager get videosRefs {
    final manager = $$VideosTableTableManager(
      $_db,
      $_db.videos,
    ).filter((f) => f.channelId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_videosRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ChannelsTableFilterComposer extends Composer<_$AppDatabase, $ChannelsTable> {
  $$ChannelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get handle =>
      $composableBuilder(column: $table.handle, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get dubScore =>
      $composableBuilder(column: $table.dubScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notify =>
      $composableBuilder(column: $table.notify, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uploadsPlaylist =>
      $composableBuilder(column: $table.uploadsPlaylist, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subscriberCount =>
      $composableBuilder(column: $table.subscriberCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastVideoAt =>
      $composableBuilder(column: $table.lastVideoAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get backfillToken =>
      $composableBuilder(column: $table.backfillToken, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> videosRefs(Expression<bool> Function($$VideosTableFilterComposer f) f) {
    final $$VideosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.videos,
      getReferencedColumn: (t) => t.channelId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VideosTableFilterComposer(
            $db: $db,
            $table: $db.videos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChannelsTableOrderingComposer extends Composer<_$AppDatabase, $ChannelsTable> {
  $$ChannelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get handle =>
      $composableBuilder(column: $table.handle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get dubScore =>
      $composableBuilder(column: $table.dubScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notify =>
      $composableBuilder(column: $table.notify, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uploadsPlaylist =>
      $composableBuilder(column: $table.uploadsPlaylist, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subscriberCount =>
      $composableBuilder(column: $table.subscriberCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastVideoAt =>
      $composableBuilder(column: $table.lastVideoAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get backfillToken =>
      $composableBuilder(column: $table.backfillToken, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));
}

class $$ChannelsTableAnnotationComposer extends Composer<_$AppDatabase, $ChannelsTable> {
  $$ChannelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get handle =>
      $composableBuilder(column: $table.handle, builder: (column) => column);

  GeneratedColumn<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get state => $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get contentType =>
      $composableBuilder(column: $table.contentType, builder: (column) => column);

  GeneratedColumn<double> get dubScore =>
      $composableBuilder(column: $table.dubScore, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<bool> get notify => $composableBuilder(column: $table.notify, builder: (column) => column);

  GeneratedColumn<String> get uploadsPlaylist =>
      $composableBuilder(column: $table.uploadsPlaylist, builder: (column) => column);

  GeneratedColumn<int> get subscriberCount =>
      $composableBuilder(column: $table.subscriberCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastVideoAt =>
      $composableBuilder(column: $table.lastVideoAt, builder: (column) => column);

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get backfillToken =>
      $composableBuilder(column: $table.backfillToken, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  Expression<T> videosRefs<T extends Object>(Expression<T> Function($$VideosTableAnnotationComposer a) f) {
    final $$VideosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.videos,
      getReferencedColumn: (t) => t.channelId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$VideosTableAnnotationComposer(
            $db: $db,
            $table: $db.videos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChannelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChannelsTable,
          Channel,
          $$ChannelsTableFilterComposer,
          $$ChannelsTableOrderingComposer,
          $$ChannelsTableAnnotationComposer,
          $$ChannelsTableCreateCompanionBuilder,
          $$ChannelsTableUpdateCompanionBuilder,
          (Channel, $$ChannelsTableReferences),
          Channel,
          PrefetchHooks Function({bool videosRefs})
        > {
  $$ChannelsTableTableManager(_$AppDatabase db, $ChannelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChannelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChannelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ChannelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> handle = const Value.absent(),
                Value<String?> avatarUrl = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> contentType = const Value.absent(),
                Value<double?> dubScore = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<bool> notify = const Value.absent(),
                Value<String?> uploadsPlaylist = const Value.absent(),
                Value<int?> subscriberCount = const Value.absent(),
                Value<DateTime?> lastVideoAt = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> backfillToken = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChannelsCompanion(
                id: id,
                title: title,
                handle: handle,
                avatarUrl: avatarUrl,
                description: description,
                language: language,
                state: state,
                contentType: contentType,
                dubScore: dubScore,
                favorite: favorite,
                notify: notify,
                uploadsPlaylist: uploadsPlaylist,
                subscriberCount: subscriberCount,
                lastVideoAt: lastVideoAt,
                checkedAt: checkedAt,
                lastError: lastError,
                backfillToken: backfillToken,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> handle = const Value.absent(),
                Value<String?> avatarUrl = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> contentType = const Value.absent(),
                Value<double?> dubScore = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<bool> notify = const Value.absent(),
                Value<String?> uploadsPlaylist = const Value.absent(),
                Value<int?> subscriberCount = const Value.absent(),
                Value<DateTime?> lastVideoAt = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> backfillToken = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChannelsCompanion.insert(
                id: id,
                title: title,
                handle: handle,
                avatarUrl: avatarUrl,
                description: description,
                language: language,
                state: state,
                contentType: contentType,
                dubScore: dubScore,
                favorite: favorite,
                notify: notify,
                uploadsPlaylist: uploadsPlaylist,
                subscriberCount: subscriberCount,
                lastVideoAt: lastVideoAt,
                checkedAt: checkedAt,
                lastError: lastError,
                backfillToken: backfillToken,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (e.readTable<$ChannelsTable, Channel>(table), $$ChannelsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({videosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (videosRefs) db.videos],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (videosRefs)
                    await $_getPrefetchedDataByColumns<Channel, $ChannelsTable, Video, $VideosTable>(
                      currentTable: table,
                      referencedTable: $$ChannelsTableReferences._videosRefsTable(db),
                      managerFromTypedResult: (p0) => $$ChannelsTableReferences(db, table, p0).videosRefs,
                      currentColumn: 'id',
                      referencedColumn: 'channel_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ChannelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChannelsTable,
      Channel,
      $$ChannelsTableFilterComposer,
      $$ChannelsTableOrderingComposer,
      $$ChannelsTableAnnotationComposer,
      $$ChannelsTableCreateCompanionBuilder,
      $$ChannelsTableUpdateCompanionBuilder,
      (Channel, $$ChannelsTableReferences),
      Channel,
      PrefetchHooks Function({bool videosRefs})
    >;
typedef $$VideosTableCreateCompanionBuilder = VideosCompanion Function({
  required String id,
  required String channelId,
  required String title,
  Value<String?> description,
  Value<String?> thumbnailUrl,
  Value<DateTime?> publishedAt,
  Value<int?> durationSec,
  Value<int?> viewCount,
  Value<bool> embeddable,
  Value<bool> removed,
  Value<DateTime> fetchedAt,
  Value<String> type,
  Value<String> language,
  Value<String?> parsedTitle,
  Value<double?> chapterFrom,
  Value<double?> chapterTo,
  Value<int?> season,
  Value<int?> part,
  Value<int?> workId,
  Value<int?> suggestedWorkId,
  Value<double?> confidence,
  Value<bool> manual,
  Value<int> rowid,
});
typedef $$VideosTableUpdateCompanionBuilder = VideosCompanion Function({
  Value<String> id,
  Value<String> channelId,
  Value<String> title,
  Value<String?> description,
  Value<String?> thumbnailUrl,
  Value<DateTime?> publishedAt,
  Value<int?> durationSec,
  Value<int?> viewCount,
  Value<bool> embeddable,
  Value<bool> removed,
  Value<DateTime> fetchedAt,
  Value<String> type,
  Value<String> language,
  Value<String?> parsedTitle,
  Value<double?> chapterFrom,
  Value<double?> chapterTo,
  Value<int?> season,
  Value<int?> part,
  Value<int?> workId,
  Value<int?> suggestedWorkId,
  Value<double?> confidence,
  Value<bool> manual,
  Value<int> rowid,
});

final class $$VideosTableReferences extends BaseReferences<_$AppDatabase, $VideosTable, Video> {
  $$VideosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ChannelsTable _channelIdTable(_$AppDatabase db) =>
      db.channels.createAlias('videos__channel_id__channels__id');

  $$ChannelsTableProcessedTableManager get channelId {
    final $_column = $_itemColumn<String>('channel_id')!;

    final manager = $$ChannelsTableTableManager($_db, $_db.channels).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_channelIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $WorksTable _workIdTable(_$AppDatabase db) => db.works.createAlias('videos__work_id__works__id');

  $$WorksTableProcessedTableManager? get workId {
    final $_column = $_itemColumn<int>('work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $WorksTable _suggestedWorkIdTable(_$AppDatabase db) =>
      db.works.createAlias('videos__suggested_work_id__works__id');

  $$WorksTableProcessedTableManager? get suggestedWorkId {
    final $_column = $_itemColumn<int>('suggested_work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_suggestedWorkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$VideosTableFilterComposer extends Composer<_$AppDatabase, $VideosTable> {
  $$VideosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get viewCount =>
      $composableBuilder(column: $table.viewCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get embeddable =>
      $composableBuilder(column: $table.embeddable, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get parsedTitle =>
      $composableBuilder(column: $table.parsedTitle, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapterFrom =>
      $composableBuilder(column: $table.chapterFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapterTo =>
      $composableBuilder(column: $table.chapterTo, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get season =>
      $composableBuilder(column: $table.season, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get manual =>
      $composableBuilder(column: $table.manual, builder: (column) => ColumnFilters(column));

  $$ChannelsTableFilterComposer get channelId {
    final $$ChannelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.channelId,
      referencedTable: $db.channels,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChannelsTableFilterComposer(
            $db: $db,
            $table: $db.channels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableFilterComposer get suggestedWorkId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.suggestedWorkId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VideosTableOrderingComposer extends Composer<_$AppDatabase, $VideosTable> {
  $$VideosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get viewCount =>
      $composableBuilder(column: $table.viewCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get embeddable =>
      $composableBuilder(column: $table.embeddable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get parsedTitle =>
      $composableBuilder(column: $table.parsedTitle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapterFrom =>
      $composableBuilder(column: $table.chapterFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapterTo =>
      $composableBuilder(column: $table.chapterTo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get season =>
      $composableBuilder(column: $table.season, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get part =>
      $composableBuilder(column: $table.part, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get manual =>
      $composableBuilder(column: $table.manual, builder: (column) => ColumnOrderings(column));

  $$ChannelsTableOrderingComposer get channelId {
    final $$ChannelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.channelId,
      referencedTable: $db.channels,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChannelsTableOrderingComposer(
            $db: $db,
            $table: $db.channels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableOrderingComposer get suggestedWorkId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.suggestedWorkId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VideosTableAnnotationComposer extends Composer<_$AppDatabase, $VideosTable> {
  $$VideosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt =>
      $composableBuilder(column: $table.publishedAt, builder: (column) => column);

  GeneratedColumn<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => column);

  GeneratedColumn<int> get viewCount =>
      $composableBuilder(column: $table.viewCount, builder: (column) => column);

  GeneratedColumn<bool> get embeddable =>
      $composableBuilder(column: $table.embeddable, builder: (column) => column);

  GeneratedColumn<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<String> get type => $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get parsedTitle =>
      $composableBuilder(column: $table.parsedTitle, builder: (column) => column);

  GeneratedColumn<double> get chapterFrom =>
      $composableBuilder(column: $table.chapterFrom, builder: (column) => column);

  GeneratedColumn<double> get chapterTo =>
      $composableBuilder(column: $table.chapterTo, builder: (column) => column);

  GeneratedColumn<int> get season => $composableBuilder(column: $table.season, builder: (column) => column);

  GeneratedColumn<int> get part => $composableBuilder(column: $table.part, builder: (column) => column);

  GeneratedColumn<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => column);

  GeneratedColumn<bool> get manual => $composableBuilder(column: $table.manual, builder: (column) => column);

  $$ChannelsTableAnnotationComposer get channelId {
    final $$ChannelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.channelId,
      referencedTable: $db.channels,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChannelsTableAnnotationComposer(
            $db: $db,
            $table: $db.channels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableAnnotationComposer get suggestedWorkId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.suggestedWorkId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VideosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VideosTable,
          Video,
          $$VideosTableFilterComposer,
          $$VideosTableOrderingComposer,
          $$VideosTableAnnotationComposer,
          $$VideosTableCreateCompanionBuilder,
          $$VideosTableUpdateCompanionBuilder,
          (Video, $$VideosTableReferences),
          Video,
          PrefetchHooks Function({bool channelId, bool workId, bool suggestedWorkId})
        > {
  $$VideosTableTableManager(_$AppDatabase db, $VideosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$VideosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$VideosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$VideosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> channelId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<int?> durationSec = const Value.absent(),
                Value<int?> viewCount = const Value.absent(),
                Value<bool> embeddable = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String?> parsedTitle = const Value.absent(),
                Value<double?> chapterFrom = const Value.absent(),
                Value<double?> chapterTo = const Value.absent(),
                Value<int?> season = const Value.absent(),
                Value<int?> part = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<int?> suggestedWorkId = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<bool> manual = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VideosCompanion(
                id: id,
                channelId: channelId,
                title: title,
                description: description,
                thumbnailUrl: thumbnailUrl,
                publishedAt: publishedAt,
                durationSec: durationSec,
                viewCount: viewCount,
                embeddable: embeddable,
                removed: removed,
                fetchedAt: fetchedAt,
                type: type,
                language: language,
                parsedTitle: parsedTitle,
                chapterFrom: chapterFrom,
                chapterTo: chapterTo,
                season: season,
                part: part,
                workId: workId,
                suggestedWorkId: suggestedWorkId,
                confidence: confidence,
                manual: manual,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String channelId,
                required String title,
                Value<String?> description = const Value.absent(),
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<int?> durationSec = const Value.absent(),
                Value<int?> viewCount = const Value.absent(),
                Value<bool> embeddable = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String?> parsedTitle = const Value.absent(),
                Value<double?> chapterFrom = const Value.absent(),
                Value<double?> chapterTo = const Value.absent(),
                Value<int?> season = const Value.absent(),
                Value<int?> part = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<int?> suggestedWorkId = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<bool> manual = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VideosCompanion.insert(
                id: id,
                channelId: channelId,
                title: title,
                description: description,
                thumbnailUrl: thumbnailUrl,
                publishedAt: publishedAt,
                durationSec: durationSec,
                viewCount: viewCount,
                embeddable: embeddable,
                removed: removed,
                fetchedAt: fetchedAt,
                type: type,
                language: language,
                parsedTitle: parsedTitle,
                chapterFrom: chapterFrom,
                chapterTo: chapterTo,
                season: season,
                part: part,
                workId: workId,
                suggestedWorkId: suggestedWorkId,
                confidence: confidence,
                manual: manual,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$VideosTable, Video>(table), $$VideosTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({channelId = false, workId = false, suggestedWorkId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (channelId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.channelId,
                        referencedTable: $$VideosTableReferences._channelIdTable(db),
                        referencedColumn: $$VideosTableReferences._channelIdTable(db).id,
                      ) as T;
                    }
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$VideosTableReferences._workIdTable(db),
                        referencedColumn: $$VideosTableReferences._workIdTable(db).id,
                      ) as T;
                    }
                    if (suggestedWorkId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.suggestedWorkId,
                        referencedTable: $$VideosTableReferences._suggestedWorkIdTable(db),
                        referencedColumn: $$VideosTableReferences._suggestedWorkIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$VideosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VideosTable,
      Video,
      $$VideosTableFilterComposer,
      $$VideosTableOrderingComposer,
      $$VideosTableAnnotationComposer,
      $$VideosTableCreateCompanionBuilder,
      $$VideosTableUpdateCompanionBuilder,
      (Video, $$VideosTableReferences),
      Video,
      PrefetchHooks Function({bool channelId, bool workId, bool suggestedWorkId})
    >;
typedef $$MatchCorrectionsTableCreateCompanionBuilder = MatchCorrectionsCompanion Function({
  required String norm,
  Value<int?> workId,
  Value<int> rowid,
});
typedef $$MatchCorrectionsTableUpdateCompanionBuilder = MatchCorrectionsCompanion Function({
  Value<String> norm,
  Value<int?> workId,
  Value<int> rowid,
});

final class $$MatchCorrectionsTableReferences
    extends BaseReferences<_$AppDatabase, $MatchCorrectionsTable, MatchCorrection> {
  $$MatchCorrectionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('match_corrections__work_id__works__id');

  $$WorksTableProcessedTableManager? get workId {
    final $_column = $_itemColumn<int>('work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MatchCorrectionsTableFilterComposer extends Composer<_$AppDatabase, $MatchCorrectionsTable> {
  $$MatchCorrectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get norm =>
      $composableBuilder(column: $table.norm, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchCorrectionsTableOrderingComposer extends Composer<_$AppDatabase, $MatchCorrectionsTable> {
  $$MatchCorrectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get norm =>
      $composableBuilder(column: $table.norm, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchCorrectionsTableAnnotationComposer extends Composer<_$AppDatabase, $MatchCorrectionsTable> {
  $$MatchCorrectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get norm => $composableBuilder(column: $table.norm, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchCorrectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MatchCorrectionsTable,
          MatchCorrection,
          $$MatchCorrectionsTableFilterComposer,
          $$MatchCorrectionsTableOrderingComposer,
          $$MatchCorrectionsTableAnnotationComposer,
          $$MatchCorrectionsTableCreateCompanionBuilder,
          $$MatchCorrectionsTableUpdateCompanionBuilder,
          (MatchCorrection, $$MatchCorrectionsTableReferences),
          MatchCorrection,
          PrefetchHooks Function({bool workId})
        > {
  $$MatchCorrectionsTableTableManager(_$AppDatabase db, $MatchCorrectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MatchCorrectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MatchCorrectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MatchCorrectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> norm = const Value.absent(),
            Value<int?> workId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MatchCorrectionsCompanion(norm: norm, workId: workId, rowid: rowid),
          createCompanionCallback: ({
            required String norm,
            Value<int?> workId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MatchCorrectionsCompanion.insert(norm: norm, workId: workId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MatchCorrectionsTable, MatchCorrection>(table),
                  $$MatchCorrectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$MatchCorrectionsTableReferences._workIdTable(db),
                        referencedColumn: $$MatchCorrectionsTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MatchCorrectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MatchCorrectionsTable,
      MatchCorrection,
      $$MatchCorrectionsTableFilterComposer,
      $$MatchCorrectionsTableOrderingComposer,
      $$MatchCorrectionsTableAnnotationComposer,
      $$MatchCorrectionsTableCreateCompanionBuilder,
      $$MatchCorrectionsTableUpdateCompanionBuilder,
      (MatchCorrection, $$MatchCorrectionsTableReferences),
      MatchCorrection,
      PrefetchHooks Function({bool workId})
    >;
typedef $$LibraryEntriesTableCreateCompanionBuilder = LibraryEntriesCompanion Function({
  Value<int> workId,
  Value<String> status,
  Value<bool> favorite,
  Value<int?> rating,
  Value<String?> notes,
  Value<bool> notesSpoiler,
  Value<double?> chapterRead,
  Value<double?> chapterWatched,
  Value<String?> preferredChannelId,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
});
typedef $$LibraryEntriesTableUpdateCompanionBuilder = LibraryEntriesCompanion Function({
  Value<int> workId,
  Value<String> status,
  Value<bool> favorite,
  Value<int?> rating,
  Value<String?> notes,
  Value<bool> notesSpoiler,
  Value<double?> chapterRead,
  Value<double?> chapterWatched,
  Value<String?> preferredChannelId,
  Value<DateTime> addedAt,
  Value<DateTime> updatedAt,
});

final class $$LibraryEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $LibraryEntriesTable, LibraryEntry> {
  $$LibraryEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('library_entries__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LibraryEntriesTableFilterComposer extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get notesSpoiler =>
      $composableBuilder(column: $table.notesSpoiler, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapterRead =>
      $composableBuilder(column: $table.chapterRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapterWatched =>
      $composableBuilder(column: $table.chapterWatched, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get preferredChannelId =>
      $composableBuilder(column: $table.preferredChannelId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LibraryEntriesTableOrderingComposer extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get notesSpoiler =>
      $composableBuilder(column: $table.notesSpoiler, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapterRead =>
      $composableBuilder(column: $table.chapterRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapterWatched =>
      $composableBuilder(column: $table.chapterWatched, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get preferredChannelId =>
      $composableBuilder(column: $table.preferredChannelId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LibraryEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $LibraryEntriesTable> {
  $$LibraryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<int> get rating => $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get notesSpoiler =>
      $composableBuilder(column: $table.notesSpoiler, builder: (column) => column);

  GeneratedColumn<double> get chapterRead =>
      $composableBuilder(column: $table.chapterRead, builder: (column) => column);

  GeneratedColumn<double> get chapterWatched =>
      $composableBuilder(column: $table.chapterWatched, builder: (column) => column);

  GeneratedColumn<String> get preferredChannelId =>
      $composableBuilder(column: $table.preferredChannelId, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LibraryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryEntriesTable,
          LibraryEntry,
          $$LibraryEntriesTableFilterComposer,
          $$LibraryEntriesTableOrderingComposer,
          $$LibraryEntriesTableAnnotationComposer,
          $$LibraryEntriesTableCreateCompanionBuilder,
          $$LibraryEntriesTableUpdateCompanionBuilder,
          (LibraryEntry, $$LibraryEntriesTableReferences),
          LibraryEntry,
          PrefetchHooks Function({bool workId})
        > {
  $$LibraryEntriesTableTableManager(_$AppDatabase db, $LibraryEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LibraryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LibraryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LibraryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> workId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> notesSpoiler = const Value.absent(),
                Value<double?> chapterRead = const Value.absent(),
                Value<double?> chapterWatched = const Value.absent(),
                Value<String?> preferredChannelId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LibraryEntriesCompanion(
                workId: workId,
                status: status,
                favorite: favorite,
                rating: rating,
                notes: notes,
                notesSpoiler: notesSpoiler,
                chapterRead: chapterRead,
                chapterWatched: chapterWatched,
                preferredChannelId: preferredChannelId,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> workId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> notesSpoiler = const Value.absent(),
                Value<double?> chapterRead = const Value.absent(),
                Value<double?> chapterWatched = const Value.absent(),
                Value<String?> preferredChannelId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LibraryEntriesCompanion.insert(
                workId: workId,
                status: status,
                favorite: favorite,
                rating: rating,
                notes: notes,
                notesSpoiler: notesSpoiler,
                chapterRead: chapterRead,
                chapterWatched: chapterWatched,
                preferredChannelId: preferredChannelId,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibraryEntriesTable, LibraryEntry>(table),
                  $$LibraryEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$LibraryEntriesTableReferences._workIdTable(db),
                        referencedColumn: $$LibraryEntriesTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LibraryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryEntriesTable,
      LibraryEntry,
      $$LibraryEntriesTableFilterComposer,
      $$LibraryEntriesTableOrderingComposer,
      $$LibraryEntriesTableAnnotationComposer,
      $$LibraryEntriesTableCreateCompanionBuilder,
      $$LibraryEntriesTableUpdateCompanionBuilder,
      (LibraryEntry, $$LibraryEntriesTableReferences),
      LibraryEntry,
      PrefetchHooks Function({bool workId})
    >;
typedef $$AnimeEntriesTableCreateCompanionBuilder = AnimeEntriesCompanion Function({
  required String animeId,
  required String title,
  Value<String?> titleEn,
  Value<String?> coverUrl,
  Value<String> status,
  Value<int> episode,
  Value<int?> total,
  Value<int?> aired,
  Value<DateTime> checkedAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$AnimeEntriesTableUpdateCompanionBuilder = AnimeEntriesCompanion Function({
  Value<String> animeId,
  Value<String> title,
  Value<String?> titleEn,
  Value<String?> coverUrl,
  Value<String> status,
  Value<int> episode,
  Value<int?> total,
  Value<int?> aired,
  Value<DateTime> checkedAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$AnimeEntriesTableFilterComposer extends Composer<_$AppDatabase, $AnimeEntriesTable> {
  $$AnimeEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get episode =>
      $composableBuilder(column: $table.episode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get aired =>
      $composableBuilder(column: $table.aired, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$AnimeEntriesTableOrderingComposer extends Composer<_$AppDatabase, $AnimeEntriesTable> {
  $$AnimeEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get episode =>
      $composableBuilder(column: $table.episode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get aired =>
      $composableBuilder(column: $table.aired, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AnimeEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $AnimeEntriesTable> {
  $$AnimeEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get animeId =>
      $composableBuilder(column: $table.animeId, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get episode => $composableBuilder(column: $table.episode, builder: (column) => column);

  GeneratedColumn<int> get total => $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<int> get aired => $composableBuilder(column: $table.aired, builder: (column) => column);

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AnimeEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnimeEntriesTable,
          AnimeEntry,
          $$AnimeEntriesTableFilterComposer,
          $$AnimeEntriesTableOrderingComposer,
          $$AnimeEntriesTableAnnotationComposer,
          $$AnimeEntriesTableCreateCompanionBuilder,
          $$AnimeEntriesTableUpdateCompanionBuilder,
          (AnimeEntry, BaseReferences<_$AppDatabase, $AnimeEntriesTable, AnimeEntry>),
          AnimeEntry,
          PrefetchHooks Function()
        > {
  $$AnimeEntriesTableTableManager(_$AppDatabase db, $AnimeEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AnimeEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AnimeEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AnimeEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> animeId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleEn = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> episode = const Value.absent(),
                Value<int?> total = const Value.absent(),
                Value<int?> aired = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeEntriesCompanion(
                animeId: animeId,
                title: title,
                titleEn: titleEn,
                coverUrl: coverUrl,
                status: status,
                episode: episode,
                total: total,
                aired: aired,
                checkedAt: checkedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String animeId,
                required String title,
                Value<String?> titleEn = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> episode = const Value.absent(),
                Value<int?> total = const Value.absent(),
                Value<int?> aired = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnimeEntriesCompanion.insert(
                animeId: animeId,
                title: title,
                titleEn: titleEn,
                coverUrl: coverUrl,
                status: status,
                episode: episode,
                total: total,
                aired: aired,
                checkedAt: checkedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnimeEntriesTable, AnimeEntry>(table),
                  BaseReferences<_$AppDatabase, $AnimeEntriesTable, AnimeEntry>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnimeEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnimeEntriesTable,
      AnimeEntry,
      $$AnimeEntriesTableFilterComposer,
      $$AnimeEntriesTableOrderingComposer,
      $$AnimeEntriesTableAnnotationComposer,
      $$AnimeEntriesTableCreateCompanionBuilder,
      $$AnimeEntriesTableUpdateCompanionBuilder,
      (AnimeEntry, BaseReferences<_$AppDatabase, $AnimeEntriesTable, AnimeEntry>),
      AnimeEntry,
      PrefetchHooks Function()
    >;
typedef $$CollectionsTableCreateCompanionBuilder = CollectionsCompanion Function({
  Value<int> id,
  required String name,
  Value<DateTime> createdAt,
});
typedef $$CollectionsTableUpdateCompanionBuilder = CollectionsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<DateTime> createdAt,
});

final class $$CollectionsTableReferences
    extends BaseReferences<_$AppDatabase, $CollectionsTable, Collection> {
  $$CollectionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CollectionEntriesTable, List<CollectionEntry>> _collectionEntriesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.collectionEntries,
    aliasName: 'collections__id__collection_entries__collection_id',
  );

  $$CollectionEntriesTableProcessedTableManager get collectionEntriesRefs {
    final manager = $$CollectionEntriesTableTableManager(
      $_db,
      $_db.collectionEntries,
    ).filter((f) => f.collectionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_collectionEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CollectionsTableFilterComposer extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> collectionEntriesRefs(
    Expression<bool> Function($$CollectionEntriesTableFilterComposer f) f,
  ) {
    final $$CollectionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionEntries,
      getReferencedColumn: (t) => t.collectionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.collectionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CollectionsTableOrderingComposer extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$CollectionsTableAnnotationComposer extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> collectionEntriesRefs<T extends Object>(
    Expression<T> Function($$CollectionEntriesTableAnnotationComposer a) f,
  ) {
    final $$CollectionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionEntries,
      getReferencedColumn: (t) => t.collectionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.collectionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CollectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionsTable,
          Collection,
          $$CollectionsTableFilterComposer,
          $$CollectionsTableOrderingComposer,
          $$CollectionsTableAnnotationComposer,
          $$CollectionsTableCreateCompanionBuilder,
          $$CollectionsTableUpdateCompanionBuilder,
          (Collection, $$CollectionsTableReferences),
          Collection,
          PrefetchHooks Function({bool collectionEntriesRefs})
        > {
  $$CollectionsTableTableManager(_$AppDatabase db, $CollectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) => CollectionsCompanion(id: id, name: name, createdAt: createdAt),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<DateTime> createdAt = const Value.absent(),
          }) => CollectionsCompanion.insert(id: id, name: name, createdAt: createdAt),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionsTable, Collection>(table),
                  $$CollectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({collectionEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (collectionEntriesRefs) db.collectionEntries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (collectionEntriesRefs)
                    await $_getPrefetchedDataByColumns<
                      Collection,
                      $CollectionsTable,
                      CollectionEntry,
                      $CollectionEntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$CollectionsTableReferences._collectionEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CollectionsTableReferences(db, table, p0).collectionEntriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'collection_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionsTable,
      Collection,
      $$CollectionsTableFilterComposer,
      $$CollectionsTableOrderingComposer,
      $$CollectionsTableAnnotationComposer,
      $$CollectionsTableCreateCompanionBuilder,
      $$CollectionsTableUpdateCompanionBuilder,
      (Collection, $$CollectionsTableReferences),
      Collection,
      PrefetchHooks Function({bool collectionEntriesRefs})
    >;
typedef $$CollectionEntriesTableCreateCompanionBuilder = CollectionEntriesCompanion Function({
  required int collectionId,
  required int workId,
  Value<int> rowid,
});
typedef $$CollectionEntriesTableUpdateCompanionBuilder = CollectionEntriesCompanion Function({
  Value<int> collectionId,
  Value<int> workId,
  Value<int> rowid,
});

final class $$CollectionEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $CollectionEntriesTable, CollectionEntry> {
  $$CollectionEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CollectionsTable _collectionIdTable(_$AppDatabase db) =>
      db.collections.createAlias('collection_entries__collection_id__collections__id');

  $$CollectionsTableProcessedTableManager get collectionId {
    final $_column = $_itemColumn<int>('collection_id')!;

    final manager = $$CollectionsTableTableManager(
      $_db,
      $_db.collections,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_collectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('collection_entries__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$CollectionEntriesTableFilterComposer extends Composer<_$AppDatabase, $CollectionEntriesTable> {
  $$CollectionEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$CollectionsTableFilterComposer get collectionId {
    final $$CollectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionsTableFilterComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionEntriesTableOrderingComposer extends Composer<_$AppDatabase, $CollectionEntriesTable> {
  $$CollectionEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$CollectionsTableOrderingComposer get collectionId {
    final $$CollectionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionsTableOrderingComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $CollectionEntriesTable> {
  $$CollectionEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$CollectionsTableAnnotationComposer get collectionId {
    final $$CollectionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CollectionsTableAnnotationComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionEntriesTable,
          CollectionEntry,
          $$CollectionEntriesTableFilterComposer,
          $$CollectionEntriesTableOrderingComposer,
          $$CollectionEntriesTableAnnotationComposer,
          $$CollectionEntriesTableCreateCompanionBuilder,
          $$CollectionEntriesTableUpdateCompanionBuilder,
          (CollectionEntry, $$CollectionEntriesTableReferences),
          CollectionEntry,
          PrefetchHooks Function({bool collectionId, bool workId})
        > {
  $$CollectionEntriesTableTableManager(_$AppDatabase db, $CollectionEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CollectionEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CollectionEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> collectionId = const Value.absent(),
            Value<int> workId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => CollectionEntriesCompanion(collectionId: collectionId, workId: workId, rowid: rowid),
          createCompanionCallback: ({
            required int collectionId,
            required int workId,
            Value<int> rowid = const Value.absent(),
          }) => CollectionEntriesCompanion.insert(collectionId: collectionId, workId: workId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionEntriesTable, CollectionEntry>(table),
                  $$CollectionEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({collectionId = false, workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (collectionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.collectionId,
                        referencedTable: $$CollectionEntriesTableReferences._collectionIdTable(db),
                        referencedColumn: $$CollectionEntriesTableReferences._collectionIdTable(db).id,
                      ) as T;
                    }
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$CollectionEntriesTableReferences._workIdTable(db),
                        referencedColumn: $$CollectionEntriesTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CollectionEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionEntriesTable,
      CollectionEntry,
      $$CollectionEntriesTableFilterComposer,
      $$CollectionEntriesTableOrderingComposer,
      $$CollectionEntriesTableAnnotationComposer,
      $$CollectionEntriesTableCreateCompanionBuilder,
      $$CollectionEntriesTableUpdateCompanionBuilder,
      (CollectionEntry, $$CollectionEntriesTableReferences),
      CollectionEntry,
      PrefetchHooks Function({bool collectionId, bool workId})
    >;
typedef $$PlaybackProgressTableCreateCompanionBuilder = PlaybackProgressCompanion Function({
  required String mediaKey,
  required int positionSec,
  Value<int?> durationSec,
  Value<bool> finished,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$PlaybackProgressTableUpdateCompanionBuilder = PlaybackProgressCompanion Function({
  Value<String> mediaKey,
  Value<int> positionSec,
  Value<int?> durationSec,
  Value<bool> finished,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$PlaybackProgressTableFilterComposer extends Composer<_$AppDatabase, $PlaybackProgressTable> {
  $$PlaybackProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get positionSec =>
      $composableBuilder(column: $table.positionSec, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$PlaybackProgressTableOrderingComposer extends Composer<_$AppDatabase, $PlaybackProgressTable> {
  $$PlaybackProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get positionSec =>
      $composableBuilder(column: $table.positionSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$PlaybackProgressTableAnnotationComposer extends Composer<_$AppDatabase, $PlaybackProgressTable> {
  $$PlaybackProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get positionSec =>
      $composableBuilder(column: $table.positionSec, builder: (column) => column);

  GeneratedColumn<int> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => column);

  GeneratedColumn<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PlaybackProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaybackProgressTable,
          PlaybackProgressData,
          $$PlaybackProgressTableFilterComposer,
          $$PlaybackProgressTableOrderingComposer,
          $$PlaybackProgressTableAnnotationComposer,
          $$PlaybackProgressTableCreateCompanionBuilder,
          $$PlaybackProgressTableUpdateCompanionBuilder,
          (PlaybackProgressData, BaseReferences<_$AppDatabase, $PlaybackProgressTable, PlaybackProgressData>),
          PlaybackProgressData,
          PrefetchHooks Function()
        > {
  $$PlaybackProgressTableTableManager(_$AppDatabase db, $PlaybackProgressTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlaybackProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlaybackProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<int> positionSec = const Value.absent(),
                Value<int?> durationSec = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaybackProgressCompanion(
                mediaKey: mediaKey,
                positionSec: positionSec,
                durationSec: durationSec,
                finished: finished,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                required int positionSec,
                Value<int?> durationSec = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaybackProgressCompanion.insert(
                mediaKey: mediaKey,
                positionSec: positionSec,
                durationSec: durationSec,
                finished: finished,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaybackProgressTable, PlaybackProgressData>(table),
                  BaseReferences<_$AppDatabase, $PlaybackProgressTable, PlaybackProgressData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlaybackProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaybackProgressTable,
      PlaybackProgressData,
      $$PlaybackProgressTableFilterComposer,
      $$PlaybackProgressTableOrderingComposer,
      $$PlaybackProgressTableAnnotationComposer,
      $$PlaybackProgressTableCreateCompanionBuilder,
      $$PlaybackProgressTableUpdateCompanionBuilder,
      (PlaybackProgressData, BaseReferences<_$AppDatabase, $PlaybackProgressTable, PlaybackProgressData>),
      PlaybackProgressData,
      PrefetchHooks Function()
    >;
typedef $$WatchHistoryTableCreateCompanionBuilder = WatchHistoryCompanion Function({
  Value<int> id,
  required String mediaKey,
  Value<DateTime> watchedAt,
  Value<int> seconds,
});
typedef $$WatchHistoryTableUpdateCompanionBuilder = WatchHistoryCompanion Function({
  Value<int> id,
  Value<String> mediaKey,
  Value<DateTime> watchedAt,
  Value<int> seconds,
});

class $$WatchHistoryTableFilterComposer extends Composer<_$AppDatabase, $WatchHistoryTable> {
  $$WatchHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get watchedAt =>
      $composableBuilder(column: $table.watchedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => ColumnFilters(column));
}

class $$WatchHistoryTableOrderingComposer extends Composer<_$AppDatabase, $WatchHistoryTable> {
  $$WatchHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get watchedAt =>
      $composableBuilder(column: $table.watchedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => ColumnOrderings(column));
}

class $$WatchHistoryTableAnnotationComposer extends Composer<_$AppDatabase, $WatchHistoryTable> {
  $$WatchHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<DateTime> get watchedAt =>
      $composableBuilder(column: $table.watchedAt, builder: (column) => column);

  GeneratedColumn<int> get seconds => $composableBuilder(column: $table.seconds, builder: (column) => column);
}

class $$WatchHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WatchHistoryTable,
          WatchHistoryData,
          $$WatchHistoryTableFilterComposer,
          $$WatchHistoryTableOrderingComposer,
          $$WatchHistoryTableAnnotationComposer,
          $$WatchHistoryTableCreateCompanionBuilder,
          $$WatchHistoryTableUpdateCompanionBuilder,
          (WatchHistoryData, BaseReferences<_$AppDatabase, $WatchHistoryTable, WatchHistoryData>),
          WatchHistoryData,
          PrefetchHooks Function()
        > {
  $$WatchHistoryTableTableManager(_$AppDatabase db, $WatchHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WatchHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WatchHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WatchHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> mediaKey = const Value.absent(),
            Value<DateTime> watchedAt = const Value.absent(),
            Value<int> seconds = const Value.absent(),
          }) => WatchHistoryCompanion(id: id, mediaKey: mediaKey, watchedAt: watchedAt, seconds: seconds),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                Value<DateTime> watchedAt = const Value.absent(),
                Value<int> seconds = const Value.absent(),
              }) => WatchHistoryCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                watchedAt: watchedAt,
                seconds: seconds,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WatchHistoryTable, WatchHistoryData>(table),
                  BaseReferences<_$AppDatabase, $WatchHistoryTable, WatchHistoryData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WatchHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WatchHistoryTable,
      WatchHistoryData,
      $$WatchHistoryTableFilterComposer,
      $$WatchHistoryTableOrderingComposer,
      $$WatchHistoryTableAnnotationComposer,
      $$WatchHistoryTableCreateCompanionBuilder,
      $$WatchHistoryTableUpdateCompanionBuilder,
      (WatchHistoryData, BaseReferences<_$AppDatabase, $WatchHistoryTable, WatchHistoryData>),
      WatchHistoryData,
      PrefetchHooks Function()
    >;
typedef $$LocalMediaTableCreateCompanionBuilder = LocalMediaCompanion Function({
  Value<int> id,
  required String path,
  required String title,
  required String kind,
  Value<int?> sizeBytes,
  Value<int?> workId,
  Value<double?> chapter,
  Value<bool> downloaded,
  Value<DateTime> addedAt,
});
typedef $$LocalMediaTableUpdateCompanionBuilder = LocalMediaCompanion Function({
  Value<int> id,
  Value<String> path,
  Value<String> title,
  Value<String> kind,
  Value<int?> sizeBytes,
  Value<int?> workId,
  Value<double?> chapter,
  Value<bool> downloaded,
  Value<DateTime> addedAt,
});

final class $$LocalMediaTableReferences
    extends BaseReferences<_$AppDatabase, $LocalMediaTable, LocalMediaData> {
  $$LocalMediaTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('local_media__work_id__works__id');

  $$WorksTableProcessedTableManager? get workId {
    final $_column = $_itemColumn<int>('work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ReadingProgressTable, List<ReadingProgressData>> _readingProgressRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.readingProgress,
    aliasName: 'local_media__id__reading_progress__media_id',
  );

  $$ReadingProgressTableProcessedTableManager get readingProgressRefs {
    final manager = $$ReadingProgressTableTableManager(
      $_db,
      $_db.readingProgress,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_readingProgressRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$LocalMediaTableFilterComposer extends Composer<_$AppDatabase, $LocalMediaTable> {
  $$LocalMediaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get downloaded =>
      $composableBuilder(column: $table.downloaded, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> readingProgressRefs(Expression<bool> Function($$ReadingProgressTableFilterComposer f) f) {
    final $$ReadingProgressTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingProgress,
      getReferencedColumn: (t) => t.mediaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ReadingProgressTableFilterComposer(
            $db: $db,
            $table: $db.readingProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalMediaTableOrderingComposer extends Composer<_$AppDatabase, $LocalMediaTable> {
  $$LocalMediaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get downloaded =>
      $composableBuilder(column: $table.downloaded, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalMediaTableAnnotationComposer extends Composer<_$AppDatabase, $LocalMediaTable> {
  $$LocalMediaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<double> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<bool> get downloaded =>
      $composableBuilder(column: $table.downloaded, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> readingProgressRefs<T extends Object>(
    Expression<T> Function($$ReadingProgressTableAnnotationComposer a) f,
  ) {
    final $$ReadingProgressTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingProgress,
      getReferencedColumn: (t) => t.mediaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ReadingProgressTableAnnotationComposer(
            $db: $db,
            $table: $db.readingProgress,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalMediaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMediaTable,
          LocalMediaData,
          $$LocalMediaTableFilterComposer,
          $$LocalMediaTableOrderingComposer,
          $$LocalMediaTableAnnotationComposer,
          $$LocalMediaTableCreateCompanionBuilder,
          $$LocalMediaTableUpdateCompanionBuilder,
          (LocalMediaData, $$LocalMediaTableReferences),
          LocalMediaData,
          PrefetchHooks Function({bool workId, bool readingProgressRefs})
        > {
  $$LocalMediaTableTableManager(_$AppDatabase db, $LocalMediaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalMediaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalMediaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalMediaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<double?> chapter = const Value.absent(),
                Value<bool> downloaded = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => LocalMediaCompanion(
                id: id,
                path: path,
                title: title,
                kind: kind,
                sizeBytes: sizeBytes,
                workId: workId,
                chapter: chapter,
                downloaded: downloaded,
                addedAt: addedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String path,
                required String title,
                required String kind,
                Value<int?> sizeBytes = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<double?> chapter = const Value.absent(),
                Value<bool> downloaded = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => LocalMediaCompanion.insert(
                id: id,
                path: path,
                title: title,
                kind: kind,
                sizeBytes: sizeBytes,
                workId: workId,
                chapter: chapter,
                downloaded: downloaded,
                addedAt: addedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMediaTable, LocalMediaData>(table),
                  $$LocalMediaTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false, readingProgressRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (readingProgressRefs) db.readingProgress],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$LocalMediaTableReferences._workIdTable(db),
                        referencedColumn: $$LocalMediaTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (readingProgressRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalMediaData,
                      $LocalMediaTable,
                      ReadingProgressData,
                      $ReadingProgressTable
                    >(
                      currentTable: table,
                      referencedTable: $$LocalMediaTableReferences._readingProgressRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LocalMediaTableReferences(db, table, p0).readingProgressRefs,
                      currentColumn: 'id',
                      referencedColumn: 'media_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LocalMediaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMediaTable,
      LocalMediaData,
      $$LocalMediaTableFilterComposer,
      $$LocalMediaTableOrderingComposer,
      $$LocalMediaTableAnnotationComposer,
      $$LocalMediaTableCreateCompanionBuilder,
      $$LocalMediaTableUpdateCompanionBuilder,
      (LocalMediaData, $$LocalMediaTableReferences),
      LocalMediaData,
      PrefetchHooks Function({bool workId, bool readingProgressRefs})
    >;
typedef $$ReadingProgressTableCreateCompanionBuilder = ReadingProgressCompanion Function({
  Value<int> mediaId,
  required int page,
  required int pageCount,
  Value<DateTime> updatedAt,
});
typedef $$ReadingProgressTableUpdateCompanionBuilder = ReadingProgressCompanion Function({
  Value<int> mediaId,
  Value<int> page,
  Value<int> pageCount,
  Value<DateTime> updatedAt,
});

final class $$ReadingProgressTableReferences
    extends BaseReferences<_$AppDatabase, $ReadingProgressTable, ReadingProgressData> {
  $$ReadingProgressTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalMediaTable _mediaIdTable(_$AppDatabase db) =>
      db.localMedia.createAlias('reading_progress__media_id__local_media__id');

  $$LocalMediaTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$LocalMediaTableTableManager(
      $_db,
      $_db.localMedia,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ReadingProgressTableFilterComposer extends Composer<_$AppDatabase, $ReadingProgressTable> {
  $$ReadingProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$LocalMediaTableFilterComposer get mediaId {
    final $$LocalMediaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.localMedia,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalMediaTableFilterComposer(
            $db: $db,
            $table: $db.localMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingProgressTableOrderingComposer extends Composer<_$AppDatabase, $ReadingProgressTable> {
  $$ReadingProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$LocalMediaTableOrderingComposer get mediaId {
    final $$LocalMediaTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.localMedia,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalMediaTableOrderingComposer(
            $db: $db,
            $table: $db.localMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingProgressTableAnnotationComposer extends Composer<_$AppDatabase, $ReadingProgressTable> {
  $$ReadingProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get page => $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$LocalMediaTableAnnotationComposer get mediaId {
    final $$LocalMediaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.localMedia,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalMediaTableAnnotationComposer(
            $db: $db,
            $table: $db.localMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingProgressTable,
          ReadingProgressData,
          $$ReadingProgressTableFilterComposer,
          $$ReadingProgressTableOrderingComposer,
          $$ReadingProgressTableAnnotationComposer,
          $$ReadingProgressTableCreateCompanionBuilder,
          $$ReadingProgressTableUpdateCompanionBuilder,
          (ReadingProgressData, $$ReadingProgressTableReferences),
          ReadingProgressData,
          PrefetchHooks Function({bool mediaId})
        > {
  $$ReadingProgressTableTableManager(_$AppDatabase db, $ReadingProgressTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReadingProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReadingProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReadingProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                Value<int> page = const Value.absent(),
                Value<int> pageCount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ReadingProgressCompanion(
                mediaId: mediaId,
                page: page,
                pageCount: pageCount,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                required int page,
                required int pageCount,
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ReadingProgressCompanion.insert(
                mediaId: mediaId,
                page: page,
                pageCount: pageCount,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingProgressTable, ReadingProgressData>(table),
                  $$ReadingProgressTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (mediaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.mediaId,
                        referencedTable: $$ReadingProgressTableReferences._mediaIdTable(db),
                        referencedColumn: $$ReadingProgressTableReferences._mediaIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReadingProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingProgressTable,
      ReadingProgressData,
      $$ReadingProgressTableFilterComposer,
      $$ReadingProgressTableOrderingComposer,
      $$ReadingProgressTableAnnotationComposer,
      $$ReadingProgressTableCreateCompanionBuilder,
      $$ReadingProgressTableUpdateCompanionBuilder,
      (ReadingProgressData, $$ReadingProgressTableReferences),
      ReadingProgressData,
      PrefetchHooks Function({bool mediaId})
    >;
typedef $$DownloadJobsTableCreateCompanionBuilder = DownloadJobsCompanion Function({
  Value<int> id,
  required String url,
  required String filePath,
  required String title,
  Value<String> state,
  Value<int> received,
  Value<int?> total,
  Value<String?> etag,
  Value<String?> error,
  Value<int?> workId,
  Value<DateTime> createdAt,
});
typedef $$DownloadJobsTableUpdateCompanionBuilder = DownloadJobsCompanion Function({
  Value<int> id,
  Value<String> url,
  Value<String> filePath,
  Value<String> title,
  Value<String> state,
  Value<int> received,
  Value<int?> total,
  Value<String?> etag,
  Value<String?> error,
  Value<int?> workId,
  Value<DateTime> createdAt,
});

final class $$DownloadJobsTableReferences
    extends BaseReferences<_$AppDatabase, $DownloadJobsTable, DownloadJob> {
  $$DownloadJobsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('download_jobs__work_id__works__id');

  $$WorksTableProcessedTableManager? get workId {
    final $_column = $_itemColumn<int>('work_id');
    if ($_column == null) return null;
    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DownloadJobsTableFilterComposer extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get received =>
      $composableBuilder(column: $table.received, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadJobsTableOrderingComposer extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get received =>
      $composableBuilder(column: $table.received, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadJobsTableAnnotationComposer extends Composer<_$AppDatabase, $DownloadJobsTable> {
  $$DownloadJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get url => $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get state => $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get received =>
      $composableBuilder(column: $table.received, builder: (column) => column);

  GeneratedColumn<int> get total => $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get etag => $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<String> get error => $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DownloadJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadJobsTable,
          DownloadJob,
          $$DownloadJobsTableFilterComposer,
          $$DownloadJobsTableOrderingComposer,
          $$DownloadJobsTableAnnotationComposer,
          $$DownloadJobsTableCreateCompanionBuilder,
          $$DownloadJobsTableUpdateCompanionBuilder,
          (DownloadJob, $$DownloadJobsTableReferences),
          DownloadJob,
          PrefetchHooks Function({bool workId})
        > {
  $$DownloadJobsTableTableManager(_$AppDatabase db, $DownloadJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DownloadJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DownloadJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DownloadJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> received = const Value.absent(),
                Value<int?> total = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DownloadJobsCompanion(
                id: id,
                url: url,
                filePath: filePath,
                title: title,
                state: state,
                received: received,
                total: total,
                etag: etag,
                error: error,
                workId: workId,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String url,
                required String filePath,
                required String title,
                Value<String> state = const Value.absent(),
                Value<int> received = const Value.absent(),
                Value<int?> total = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> workId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DownloadJobsCompanion.insert(
                id: id,
                url: url,
                filePath: filePath,
                title: title,
                state: state,
                received: received,
                total: total,
                etag: etag,
                error: error,
                workId: workId,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DownloadJobsTable, DownloadJob>(table),
                  $$DownloadJobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$DownloadJobsTableReferences._workIdTable(db),
                        referencedColumn: $$DownloadJobsTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DownloadJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadJobsTable,
      DownloadJob,
      $$DownloadJobsTableFilterComposer,
      $$DownloadJobsTableOrderingComposer,
      $$DownloadJobsTableAnnotationComposer,
      $$DownloadJobsTableCreateCompanionBuilder,
      $$DownloadJobsTableUpdateCompanionBuilder,
      (DownloadJob, $$DownloadJobsTableReferences),
      DownloadJob,
      PrefetchHooks Function({bool workId})
    >;
typedef $$ReadingSourcesTableCreateCompanionBuilder = ReadingSourcesCompanion Function({
  Value<int> id,
  required int workId,
  required String name,
  required String url,
  Value<String?> language,
  required String type,
  Value<DateTime> checkedAt,
});
typedef $$ReadingSourcesTableUpdateCompanionBuilder = ReadingSourcesCompanion Function({
  Value<int> id,
  Value<int> workId,
  Value<String> name,
  Value<String> url,
  Value<String?> language,
  Value<String> type,
  Value<DateTime> checkedAt,
});

final class $$ReadingSourcesTableReferences
    extends BaseReferences<_$AppDatabase, $ReadingSourcesTable, ReadingSource> {
  $$ReadingSourcesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorksTable _workIdTable(_$AppDatabase db) =>
      db.works.createAlias('reading_sources__work_id__works__id');

  $$WorksTableProcessedTableManager get workId {
    final $_column = $_itemColumn<int>('work_id')!;

    final manager = $$WorksTableTableManager($_db, $_db.works).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ReadingSourcesTableFilterComposer extends Composer<_$AppDatabase, $ReadingSourcesTable> {
  $$ReadingSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnFilters(column));

  $$WorksTableFilterComposer get workId {
    final $$WorksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableFilterComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingSourcesTableOrderingComposer extends Composer<_$AppDatabase, $ReadingSourcesTable> {
  $$ReadingSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => ColumnOrderings(column));

  $$WorksTableOrderingComposer get workId {
    final $$WorksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableOrderingComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingSourcesTableAnnotationComposer extends Composer<_$AppDatabase, $ReadingSourcesTable> {
  $$ReadingSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get url => $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get type => $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  $$WorksTableAnnotationComposer get workId {
    final $$WorksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workId,
      referencedTable: $db.works,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorksTableAnnotationComposer(
            $db: $db,
            $table: $db.works,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingSourcesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingSourcesTable,
          ReadingSource,
          $$ReadingSourcesTableFilterComposer,
          $$ReadingSourcesTableOrderingComposer,
          $$ReadingSourcesTableAnnotationComposer,
          $$ReadingSourcesTableCreateCompanionBuilder,
          $$ReadingSourcesTableUpdateCompanionBuilder,
          (ReadingSource, $$ReadingSourcesTableReferences),
          ReadingSource,
          PrefetchHooks Function({bool workId})
        > {
  $$ReadingSourcesTableTableManager(_$AppDatabase db, $ReadingSourcesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReadingSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReadingSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReadingSourcesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> workId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
              }) => ReadingSourcesCompanion(
                id: id,
                workId: workId,
                name: name,
                url: url,
                language: language,
                type: type,
                checkedAt: checkedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int workId,
                required String name,
                required String url,
                Value<String?> language = const Value.absent(),
                required String type,
                Value<DateTime> checkedAt = const Value.absent(),
              }) => ReadingSourcesCompanion.insert(
                id: id,
                workId: workId,
                name: name,
                url: url,
                language: language,
                type: type,
                checkedAt: checkedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingSourcesTable, ReadingSource>(table),
                  $$ReadingSourcesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (workId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workId,
                        referencedTable: $$ReadingSourcesTableReferences._workIdTable(db),
                        referencedColumn: $$ReadingSourcesTableReferences._workIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReadingSourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingSourcesTable,
      ReadingSource,
      $$ReadingSourcesTableFilterComposer,
      $$ReadingSourcesTableOrderingComposer,
      $$ReadingSourcesTableAnnotationComposer,
      $$ReadingSourcesTableCreateCompanionBuilder,
      $$ReadingSourcesTableUpdateCompanionBuilder,
      (ReadingSource, $$ReadingSourcesTableReferences),
      ReadingSource,
      PrefetchHooks Function({bool workId})
    >;
typedef $$SubscriptionsTableCreateCompanionBuilder = SubscriptionsCompanion Function({
  required String kind,
  required String target,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$SubscriptionsTableUpdateCompanionBuilder = SubscriptionsCompanion Function({
  Value<String> kind,
  Value<String> target,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$SubscriptionsTableFilterComposer extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$SubscriptionsTableOrderingComposer extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$SubscriptionsTableAnnotationComposer extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          Subscription,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (Subscription, BaseReferences<_$AppDatabase, $SubscriptionsTable, Subscription>),
          Subscription,
          PrefetchHooks Function()
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> kind = const Value.absent(),
            Value<String> target = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SubscriptionsCompanion(kind: kind, target: target, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String kind,
            required String target,
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SubscriptionsCompanion.insert(kind: kind, target: target, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, Subscription>(table),
                  BaseReferences<_$AppDatabase, $SubscriptionsTable, Subscription>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      Subscription,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (Subscription, BaseReferences<_$AppDatabase, $SubscriptionsTable, Subscription>),
      Subscription,
      PrefetchHooks Function()
    >;
typedef $$NotificationsTableCreateCompanionBuilder = NotificationsCompanion Function({
  Value<int> id,
  required String dedupeKey,
  required String kind,
  required String title,
  required String body,
  Value<String?> route,
  Value<bool> read,
  Value<bool> shown,
  Value<DateTime> createdAt,
});
typedef $$NotificationsTableUpdateCompanionBuilder = NotificationsCompanion Function({
  Value<int> id,
  Value<String> dedupeKey,
  Value<String> kind,
  Value<String> title,
  Value<String> body,
  Value<String?> route,
  Value<bool> read,
  Value<bool> shown,
  Value<DateTime> createdAt,
});

class $$NotificationsTableFilterComposer extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get shown =>
      $composableBuilder(column: $table.shown, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$NotificationsTableOrderingComposer extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get shown =>
      $composableBuilder(column: $table.shown, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$NotificationsTableAnnotationComposer extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body => $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get route => $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<bool> get read => $composableBuilder(column: $table.read, builder: (column) => column);

  GeneratedColumn<bool> get shown => $composableBuilder(column: $table.shown, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$NotificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationsTable,
          AppNotification,
          $$NotificationsTableFilterComposer,
          $$NotificationsTableOrderingComposer,
          $$NotificationsTableAnnotationComposer,
          $$NotificationsTableCreateCompanionBuilder,
          $$NotificationsTableUpdateCompanionBuilder,
          (AppNotification, BaseReferences<_$AppDatabase, $NotificationsTable, AppNotification>),
          AppNotification,
          PrefetchHooks Function()
        > {
  $$NotificationsTableTableManager(_$AppDatabase db, $NotificationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NotificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NotificationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> dedupeKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<bool> shown = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => NotificationsCompanion(
                id: id,
                dedupeKey: dedupeKey,
                kind: kind,
                title: title,
                body: body,
                route: route,
                read: read,
                shown: shown,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String dedupeKey,
                required String kind,
                required String title,
                required String body,
                Value<String?> route = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<bool> shown = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => NotificationsCompanion.insert(
                id: id,
                dedupeKey: dedupeKey,
                kind: kind,
                title: title,
                body: body,
                route: route,
                read: read,
                shown: shown,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationsTable, AppNotification>(table),
                  BaseReferences<_$AppDatabase, $NotificationsTable, AppNotification>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationsTable,
      AppNotification,
      $$NotificationsTableFilterComposer,
      $$NotificationsTableOrderingComposer,
      $$NotificationsTableAnnotationComposer,
      $$NotificationsTableCreateCompanionBuilder,
      $$NotificationsTableUpdateCompanionBuilder,
      (AppNotification, BaseReferences<_$AppDatabase, $NotificationsTable, AppNotification>),
      AppNotification,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableTableCreateCompanionBuilder = SettingsTableCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableTableUpdateCompanionBuilder = SettingsTableCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableTableFilterComposer extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableTableOrderingComposer extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableTableAnnotationComposer extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTableTable,
          SettingRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (SettingRow, BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(_$AppDatabase db, $SettingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsTableCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTableTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTableTable,
      SettingRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  required String key,
  required String value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$SyncStateTableFilterComposer extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncStateTableOrderingComposer extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncStateTableAnnotationComposer extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTable,
          SyncRow,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (SyncRow, BaseReferences<_$AppDatabase, $SyncStateTable, SyncRow>),
          SyncRow,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion(key: key, value: value, updatedAt: updatedAt, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion.insert(key: key, value: value, updatedAt: updatedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTable, SyncRow>(table),
                  BaseReferences<_$AppDatabase, $SyncStateTable, SyncRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTable,
      SyncRow,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (SyncRow, BaseReferences<_$AppDatabase, $SyncStateTable, SyncRow>),
      SyncRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$WorksTableTableManager get works => $$WorksTableTableManager(_db, _db.works);
  $$WorkTitlesTableTableManager get workTitles => $$WorkTitlesTableTableManager(_db, _db.workTitles);
  $$WorkExternalIdsTableTableManager get workExternalIds =>
      $$WorkExternalIdsTableTableManager(_db, _db.workExternalIds);
  $$GenresTableTableManager get genres => $$GenresTableTableManager(_db, _db.genres);
  $$WorkGenresTableTableManager get workGenres => $$WorkGenresTableTableManager(_db, _db.workGenres);
  $$WorkAnimeTableTableManager get workAnime => $$WorkAnimeTableTableManager(_db, _db.workAnime);
  $$AnimeVideosTableTableManager get animeVideos => $$AnimeVideosTableTableManager(_db, _db.animeVideos);
  $$WebPlacesTableTableManager get webPlaces => $$WebPlacesTableTableManager(_db, _db.webPlaces);
  $$ChaptersTableTableManager get chapters => $$ChaptersTableTableManager(_db, _db.chapters);
  $$ChapterProgressTableTableManager get chapterProgress =>
      $$ChapterProgressTableTableManager(_db, _db.chapterProgress);
  $$BookmarksTableTableManager get bookmarks => $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$WebHistoryTableTableManager get webHistory => $$WebHistoryTableTableManager(_db, _db.webHistory);
  $$DubProjectsTableTableManager get dubProjects => $$DubProjectsTableTableManager(_db, _db.dubProjects);
  $$ChannelsTableTableManager get channels => $$ChannelsTableTableManager(_db, _db.channels);
  $$VideosTableTableManager get videos => $$VideosTableTableManager(_db, _db.videos);
  $$MatchCorrectionsTableTableManager get matchCorrections =>
      $$MatchCorrectionsTableTableManager(_db, _db.matchCorrections);
  $$LibraryEntriesTableTableManager get libraryEntries =>
      $$LibraryEntriesTableTableManager(_db, _db.libraryEntries);
  $$AnimeEntriesTableTableManager get animeEntries => $$AnimeEntriesTableTableManager(_db, _db.animeEntries);
  $$CollectionsTableTableManager get collections => $$CollectionsTableTableManager(_db, _db.collections);
  $$CollectionEntriesTableTableManager get collectionEntries =>
      $$CollectionEntriesTableTableManager(_db, _db.collectionEntries);
  $$PlaybackProgressTableTableManager get playbackProgress =>
      $$PlaybackProgressTableTableManager(_db, _db.playbackProgress);
  $$WatchHistoryTableTableManager get watchHistory => $$WatchHistoryTableTableManager(_db, _db.watchHistory);
  $$LocalMediaTableTableManager get localMedia => $$LocalMediaTableTableManager(_db, _db.localMedia);
  $$ReadingProgressTableTableManager get readingProgress =>
      $$ReadingProgressTableTableManager(_db, _db.readingProgress);
  $$DownloadJobsTableTableManager get downloadJobs => $$DownloadJobsTableTableManager(_db, _db.downloadJobs);
  $$ReadingSourcesTableTableManager get readingSources =>
      $$ReadingSourcesTableTableManager(_db, _db.readingSources);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
  $$NotificationsTableTableManager get notifications =>
      $$NotificationsTableTableManager(_db, _db.notifications);
  $$SettingsTableTableTableManager get settingsTable =>
      $$SettingsTableTableTableManager(_db, _db.settingsTable);
  $$SyncStateTableTableManager get syncState => $$SyncStateTableTableManager(_db, _db.syncState);
}
