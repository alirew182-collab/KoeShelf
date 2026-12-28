import 'package:drift/drift.dart';

import '../i18n.dart';
import 'database.dart';

/// Произведение: манга, манхва, маньхуа, комикс, ранобэ.
@TableIndex(name: 'works_kind', columns: {#kind})
@TableIndex(name: 'works_updated', columns: {#updatedAt})
class Works extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get titleRu => text().nullable()();
  TextColumn get titleEn => text().nullable()();
  TextColumn get titleOriginal => text().nullable()();
  TextColumn get kind => text().withDefault(const Constant('manga'))();
  TextColumn get status => text().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get author => text().nullable()();
  TextColumn get artist => text().nullable()();
  TextColumn get coverUrl => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get descriptionEn => text().nullable()();
  RealColumn get score => real().nullable()();
  IntColumn get chapters => integer().nullable()();

  /// Место в списке популярности Shikimori; null — данных нет.
  IntColumn get popularityRank => integer().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'titles_norm', columns: {#norm})
class WorkTitles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  TextColumn get value => text()();
  TextColumn get norm => text()();
  TextColumn get lang => text().nullable()();

  /// Название добавлено пользователем и не удаляется при обновлении метаданных.
  BoolColumn get byUser => boolean().withDefault(const Constant(false))();
  @override
  List<Set<Column>> get uniqueKeys => [
    {workId, norm},
  ];
}

class WorkExternalIds extends Table {
  TextColumn get source => text()();
  TextColumn get externalId => text()();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {source, externalId};
}

/// Жанры и теги в одной таблице; различаются полем [kind]: genre или tag.
class Genres extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get kind => text().withDefault(const Constant('genre'))();

  /// Идентификатор жанра в Shikimori для серверного фильтра.
  TextColumn get shikimoriId => text().nullable()();
}

@TableIndex(name: 'work_genres_genre', columns: {#genreId})
class WorkGenres extends Table {
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  IntColumn get genreId => integer().references(Genres, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {workId, genreId};
}

/// Канал — это YouTube-канал.
class Channels extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get handle => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get language => text().withDefault(const Constant('ru'))();

  /// candidate — найден поиском, tracked — отслеживается, ignored — скрыт.
  TextColumn get state => text().withDefault(const Constant('tracked'))();
  TextColumn get contentType => text().nullable()();
  RealColumn get dubScore => real().nullable()();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  BoolColumn get notify => boolean().withDefault(const Constant(true))();
  TextColumn get uploadsPlaylist => text().nullable()();
  IntColumn get subscriberCount => integer().nullable()();
  DateTimeColumn get lastVideoAt => dateTime().nullable()();
  DateTimeColumn get checkedAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  /// Токен страницы, с которой продолжать загрузку старых видео; '' — всё загружено.
  TextColumn get backfillToken => text().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'videos_channel', columns: {#channelId, #publishedAt})
@TableIndex(name: 'videos_work', columns: {#workId})
@TableIndex(name: 'videos_published', columns: {#publishedAt})
class Videos extends Table {
  TextColumn get id => text()();
  TextColumn get channelId => text().references(Channels, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get thumbnailUrl => text().nullable()();
  DateTimeColumn get publishedAt => dateTime().nullable()();
  IntColumn get durationSec => integer().nullable()();
  IntColumn get viewCount => integer().nullable()();
  BoolColumn get embeddable => boolean().withDefault(const Constant(true))();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get fetchedAt => dateTime().withDefault(currentDateAndTime)();

  /// dub, recap, review, other.
  TextColumn get type => text().withDefault(const Constant('dub'))();
  TextColumn get language => text().withDefault(const Constant('ru'))();
  TextColumn get parsedTitle => text().nullable()();
  RealColumn get chapterFrom => real().nullable()();
  RealColumn get chapterTo => real().nullable()();
  IntColumn get season => integer().nullable()();
  IntColumn get part => integer().nullable()();

  /// Произведение; null — не сопоставлено.
  IntColumn get workId => integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();

  /// Предложенное произведение при средней уверенности.
  IntColumn get suggestedWorkId => integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();
  RealColumn get confidence => real().nullable()();

  /// Правка пользователя: автоматическое сопоставление её не меняет.
  BoolColumn get manual => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

/// Запомненное соответствие названия из видео произведению. workId = null — «не произведение».
class MatchCorrections extends Table {
  TextColumn get norm => text()();
  IntColumn get workId => integer().nullable().references(Works, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {norm};
}

class LibraryEntries extends Table {
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();

  /// watching, reading, planned, watched, read, paused, dropped.
  TextColumn get status => text().withDefault(const Constant('planned'))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  IntColumn get rating => integer().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get notesSpoiler => boolean().withDefault(const Constant(false))();
  RealColumn get chapterRead => real().nullable()();
  RealColumn get chapterWatched => real().nullable()();
  TextColumn get preferredChannelId => text().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {workId};
}

class Collections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class CollectionEntries extends Table {
  IntColumn get collectionId => integer().references(Collections, #id, onDelete: KeyAction.cascade)();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {collectionId, workId};
}

/// Прогресс просмотра. [mediaKey]: yt:ID или file:ID.
@TableIndex(name: 'playback_updated', columns: {#updatedAt})
class PlaybackProgress extends Table {
  TextColumn get mediaKey => text()();
  IntColumn get positionSec => integer()();
  IntColumn get durationSec => integer().nullable()();
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {mediaKey};
}

@TableIndex(name: 'history_at', columns: {#watchedAt})
class WatchHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  DateTimeColumn get watchedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get seconds => integer().withDefault(const Constant(0))();
}

/// Аниме, снятое по произведению.
class WorkAnime extends Table {
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  TextColumn get animeId => text()();
  TextColumn get title => text()();
  TextColumn get titleEn => text().nullable()();
  TextColumn get kind => text().nullable()();
  TextColumn get status => text().nullable()();
  IntColumn get episodes => integer().nullable()();
  IntColumn get episodesAired => integer().nullable()();
  DateTimeColumn get nextEpisodeAt => dateTime().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get coverUrl => text().nullable()();
  @override
  Set<Column> get primaryKey => {workId, animeId};
}

/// Серии на YouTube, которые пользователь добавил к аниме.
class AnimeVideos extends Table {
  TextColumn get animeId => text()();
  TextColumn get videoId => text()();
  TextColumn get title => text()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {animeId, videoId};
}

/// Видео на сайтах, которые смотрели во встроенном браузере. Место хранится в [PlaybackProgress].
class WebPlaces extends Table {
  TextColumn get key => text()();
  TextColumn get url => text()();
  TextColumn get title => text()();
  TextColumn get query => text()();
  TextColumn get source => text()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get animeId => text().nullable()();
  IntColumn get workId => integer().nullable()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Локальные файлы: video, audio, cbz, pdf, epub, folder.
class LocalMedia extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  TextColumn get title => text()();
  TextColumn get kind => text()();
  IntColumn get sizeBytes => integer().nullable()();
  IntColumn get workId => integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();
  RealColumn get chapter => real().nullable()();

  /// Файл загружен приложением; только такие файлы приложение может удалять с диска.
  BoolColumn get downloaded => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

class ReadingProgress extends Table {
  IntColumn get mediaId => integer().references(LocalMedia, #id, onDelete: KeyAction.cascade)();
  IntColumn get page => integer()();
  IntColumn get pageCount => integer()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {mediaId};
}

class DownloadJobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get url => text()();
  TextColumn get filePath => text()();
  TextColumn get title => text()();

  /// queued, running, paused, done, failed, canceled.
  TextColumn get state => text().withDefault(const Constant('queued'))();
  IntColumn get received => integer().withDefault(const Constant(0))();
  IntColumn get total => integer().nullable()();
  TextColumn get etag => text().nullable()();
  TextColumn get error => text().nullable()();
  IntColumn get workId => integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class ReadingSources extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get url => text()();
  TextColumn get language => text().nullable()();

  /// official, catalog, user.
  TextColumn get type => text()();
  DateTimeColumn get checkedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  List<Set<Column>> get uniqueKeys => [
    {workId, url},
  ];
}

/// Подписки на произведение, жанр или тип. Подписка на канал — это [Channels.state].
class Subscriptions extends Table {
  TextColumn get kind => text()();
  TextColumn get target => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {kind, target};
}

@DataClassName('AppNotification')
class Notifications extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Уникальный ключ события: защищает от повторных уведомлений.
  TextColumn get dedupeKey => text().unique()();
  TextColumn get kind => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get route => text().nullable()();
  BoolColumn get read => boolean().withDefault(const Constant(false))();
  BoolColumn get shown => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('SettingRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Аниме на полке. Живёт отдельно от [Works]: у аниме свой список и счёт по сериям.
@DataClassName('AnimeEntry')
class AnimeEntries extends Table {
  TextColumn get animeId => text()();
  TextColumn get title => text()();
  TextColumn get titleEn => text().nullable()();
  TextColumn get coverUrl => text().nullable()();

  /// watching, planned, watched, paused, dropped.
  TextColumn get status => text().withDefault(const Constant('planned'))();

  /// Последняя просмотренная серия.
  IntColumn get episode => integer().withDefault(const Constant(0))();
  IntColumn get total => integer().nullable()();

  /// Сколько серий вышло при последней проверке: по нему видно новые.
  IntColumn get aired => integer().nullable()();
  DateTimeColumn get checkedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {animeId};
}

/// Служебное состояние: расход квоты, позиции синхронизации, история поиска.
@DataClassName('SyncRow')
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {key};
}

/// Глава, которую источник разрешает читать в приложении. [id] начинается с имени источника: `mdx:…`.
@TableIndex(name: 'chapters_work', columns: {#workId, #language})
class Chapters extends Table {
  TextColumn get id => text()();
  IntColumn get workId => integer().references(Works, #id, onDelete: KeyAction.cascade)();
  TextColumn get source => text()();
  TextColumn get language => text()();

  /// Номер строкой: «10.5», «Extra». Для порядка служит [sort].
  TextColumn get number => text().nullable()();
  RealColumn get sort => real().withDefault(const Constant(0))();
  TextColumn get volume => text().nullable()();
  TextColumn get title => text().nullable()();

  /// Команда перевода: её имя показывается всегда, этого требуют условия MangaDex.
  TextColumn get team => text().nullable()();
  IntColumn get pages => integer().withDefault(const Constant(0))();

  /// Глава открывается только на сайте издателя.
  TextColumn get externalUrl => text().nullable()();
  DateTimeColumn get publishedAt => dateTime().nullable()();

  /// Папка со скачанными страницами; null — главы на устройстве нет.
  TextColumn get localDir => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Место чтения главы: страница и доля внутри неё.
class ChapterProgress extends Table {
  TextColumn get chapterId => text()();
  IntColumn get workId => integer()();
  IntColumn get page => integer()();
  RealColumn get part => real().withDefault(const Constant(0))();
  IntColumn get pageCount => integer()();
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {chapterId};
}

/// Закладки: страницы сайтов, страницы глав и книг, с заметкой.
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// web, chapter, book.
  TextColumn get kind => text()();

  /// Адрес страницы либо маршрут внутри приложения.
  TextColumn get target => text()();
  TextColumn get title => text()();
  TextColumn get folder => text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override
  List<Set<Column>> get uniqueKeys => [
    {kind, target},
  ];
}

/// История встроенного браузера.
@TableIndex(name: 'web_history_at', columns: {#visitedAt})
class WebHistory extends Table {
  TextColumn get url => text()();
  TextColumn get title => text()();
  DateTimeColumn get visitedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {url};
}

/// Проект студии озвучивания. Персонажи и фразы лежат в [data], записи голоса — в папке проекта.
class DubProjects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get language => text()();
  IntColumn get workId => integer().nullable().references(Works, #id, onDelete: KeyAction.setNull)();
  TextColumn get data => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

extension AnimeEntryText on AnimeEntry {
  String get name => isEn ? titleEn ?? title : title;
}

/// Подписи произведения на языке приложения.
extension WorkText on Work {
  String get name => isEn ? titleEn ?? title : titleRu ?? title;

  /// Описание на языке приложения; null — такого нет, чужой язык молча не подставляем.
  String? get about => isEn ? descriptionEn : description;
}
