// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DbTracksTable extends DbTracks with TableInfo<$DbTracksTable, DbTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaStoreIdMeta = const VerificationMeta(
    'mediaStoreId',
  );
  @override
  late final GeneratedColumn<int> mediaStoreId = GeneratedColumn<int>(
    'media_store_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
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
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumMeta = const VerificationMeta('album');
  @override
  late final GeneratedColumn<String> album = GeneratedColumn<String>(
    'album',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<int> albumId = GeneratedColumn<int>(
    'album_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateAddedMeta = const VerificationMeta(
    'dateAdded',
  );
  @override
  late final GeneratedColumn<int> dateAdded = GeneratedColumn<int>(
    'date_added',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    mediaStoreId,
    uri,
    path,
    folder,
    title,
    artist,
    album,
    albumId,
    durationMs,
    size,
    mime,
    dateAdded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbTrack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('media_store_id')) {
      context.handle(
        _mediaStoreIdMeta,
        mediaStoreId.isAcceptableOrUnknown(
          data['media_store_id']!,
          _mediaStoreIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mediaStoreIdMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('folder')) {
      context.handle(
        _folderMeta,
        folder.isAcceptableOrUnknown(data['folder']!, _folderMeta),
      );
    } else if (isInserting) {
      context.missing(_folderMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    } else if (isInserting) {
      context.missing(_artistMeta);
    }
    if (data.containsKey('album')) {
      context.handle(
        _albumMeta,
        album.isAcceptableOrUnknown(data['album']!, _albumMeta),
      );
    } else if (isInserting) {
      context.missing(_albumMeta);
    }
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    } else if (isInserting) {
      context.missing(_albumIdMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('size')) {
      context.handle(
        _sizeMeta,
        size.isAcceptableOrUnknown(data['size']!, _sizeMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('date_added')) {
      context.handle(
        _dateAddedMeta,
        dateAdded.isAcceptableOrUnknown(data['date_added']!, _dateAddedMeta),
      );
    } else if (isInserting) {
      context.missing(_dateAddedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  DbTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbTrack(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      mediaStoreId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_store_id'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      folder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      )!,
      album: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album'],
      )!,
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}album_id'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      size: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size'],
      )!,
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      )!,
      dateAdded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_added'],
      )!,
    );
  }

  @override
  $DbTracksTable createAlias(String alias) {
    return $DbTracksTable(attachedDatabase, alias);
  }
}

class DbTrack extends DataClass implements Insertable<DbTrack> {
  final String key;
  final int mediaStoreId;
  final String uri;
  final String path;
  final String folder;
  final String title;
  final String artist;
  final String album;
  final int albumId;
  final int durationMs;
  final int size;
  final String mime;
  final int dateAdded;
  const DbTrack({
    required this.key,
    required this.mediaStoreId,
    required this.uri,
    required this.path,
    required this.folder,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.durationMs,
    required this.size,
    required this.mime,
    required this.dateAdded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['media_store_id'] = Variable<int>(mediaStoreId);
    map['uri'] = Variable<String>(uri);
    map['path'] = Variable<String>(path);
    map['folder'] = Variable<String>(folder);
    map['title'] = Variable<String>(title);
    map['artist'] = Variable<String>(artist);
    map['album'] = Variable<String>(album);
    map['album_id'] = Variable<int>(albumId);
    map['duration_ms'] = Variable<int>(durationMs);
    map['size'] = Variable<int>(size);
    map['mime'] = Variable<String>(mime);
    map['date_added'] = Variable<int>(dateAdded);
    return map;
  }

  DbTracksCompanion toCompanion(bool nullToAbsent) {
    return DbTracksCompanion(
      key: Value(key),
      mediaStoreId: Value(mediaStoreId),
      uri: Value(uri),
      path: Value(path),
      folder: Value(folder),
      title: Value(title),
      artist: Value(artist),
      album: Value(album),
      albumId: Value(albumId),
      durationMs: Value(durationMs),
      size: Value(size),
      mime: Value(mime),
      dateAdded: Value(dateAdded),
    );
  }

  factory DbTrack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbTrack(
      key: serializer.fromJson<String>(json['key']),
      mediaStoreId: serializer.fromJson<int>(json['mediaStoreId']),
      uri: serializer.fromJson<String>(json['uri']),
      path: serializer.fromJson<String>(json['path']),
      folder: serializer.fromJson<String>(json['folder']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String>(json['artist']),
      album: serializer.fromJson<String>(json['album']),
      albumId: serializer.fromJson<int>(json['albumId']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      size: serializer.fromJson<int>(json['size']),
      mime: serializer.fromJson<String>(json['mime']),
      dateAdded: serializer.fromJson<int>(json['dateAdded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'mediaStoreId': serializer.toJson<int>(mediaStoreId),
      'uri': serializer.toJson<String>(uri),
      'path': serializer.toJson<String>(path),
      'folder': serializer.toJson<String>(folder),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String>(artist),
      'album': serializer.toJson<String>(album),
      'albumId': serializer.toJson<int>(albumId),
      'durationMs': serializer.toJson<int>(durationMs),
      'size': serializer.toJson<int>(size),
      'mime': serializer.toJson<String>(mime),
      'dateAdded': serializer.toJson<int>(dateAdded),
    };
  }

  DbTrack copyWith({
    String? key,
    int? mediaStoreId,
    String? uri,
    String? path,
    String? folder,
    String? title,
    String? artist,
    String? album,
    int? albumId,
    int? durationMs,
    int? size,
    String? mime,
    int? dateAdded,
  }) => DbTrack(
    key: key ?? this.key,
    mediaStoreId: mediaStoreId ?? this.mediaStoreId,
    uri: uri ?? this.uri,
    path: path ?? this.path,
    folder: folder ?? this.folder,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    albumId: albumId ?? this.albumId,
    durationMs: durationMs ?? this.durationMs,
    size: size ?? this.size,
    mime: mime ?? this.mime,
    dateAdded: dateAdded ?? this.dateAdded,
  );
  DbTrack copyWithCompanion(DbTracksCompanion data) {
    return DbTrack(
      key: data.key.present ? data.key.value : this.key,
      mediaStoreId: data.mediaStoreId.present
          ? data.mediaStoreId.value
          : this.mediaStoreId,
      uri: data.uri.present ? data.uri.value : this.uri,
      path: data.path.present ? data.path.value : this.path,
      folder: data.folder.present ? data.folder.value : this.folder,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      album: data.album.present ? data.album.value : this.album,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      size: data.size.present ? data.size.value : this.size,
      mime: data.mime.present ? data.mime.value : this.mime,
      dateAdded: data.dateAdded.present ? data.dateAdded.value : this.dateAdded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbTrack(')
          ..write('key: $key, ')
          ..write('mediaStoreId: $mediaStoreId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('folder: $folder, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumId: $albumId, ')
          ..write('durationMs: $durationMs, ')
          ..write('size: $size, ')
          ..write('mime: $mime, ')
          ..write('dateAdded: $dateAdded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    key,
    mediaStoreId,
    uri,
    path,
    folder,
    title,
    artist,
    album,
    albumId,
    durationMs,
    size,
    mime,
    dateAdded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbTrack &&
          other.key == this.key &&
          other.mediaStoreId == this.mediaStoreId &&
          other.uri == this.uri &&
          other.path == this.path &&
          other.folder == this.folder &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.album == this.album &&
          other.albumId == this.albumId &&
          other.durationMs == this.durationMs &&
          other.size == this.size &&
          other.mime == this.mime &&
          other.dateAdded == this.dateAdded);
}

class DbTracksCompanion extends UpdateCompanion<DbTrack> {
  final Value<String> key;
  final Value<int> mediaStoreId;
  final Value<String> uri;
  final Value<String> path;
  final Value<String> folder;
  final Value<String> title;
  final Value<String> artist;
  final Value<String> album;
  final Value<int> albumId;
  final Value<int> durationMs;
  final Value<int> size;
  final Value<String> mime;
  final Value<int> dateAdded;
  final Value<int> rowid;
  const DbTracksCompanion({
    this.key = const Value.absent(),
    this.mediaStoreId = const Value.absent(),
    this.uri = const Value.absent(),
    this.path = const Value.absent(),
    this.folder = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.albumId = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.size = const Value.absent(),
    this.mime = const Value.absent(),
    this.dateAdded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DbTracksCompanion.insert({
    required String key,
    required int mediaStoreId,
    required String uri,
    required String path,
    required String folder,
    required String title,
    required String artist,
    required String album,
    required int albumId,
    required int durationMs,
    required int size,
    required String mime,
    required int dateAdded,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       mediaStoreId = Value(mediaStoreId),
       uri = Value(uri),
       path = Value(path),
       folder = Value(folder),
       title = Value(title),
       artist = Value(artist),
       album = Value(album),
       albumId = Value(albumId),
       durationMs = Value(durationMs),
       size = Value(size),
       mime = Value(mime),
       dateAdded = Value(dateAdded);
  static Insertable<DbTrack> custom({
    Expression<String>? key,
    Expression<int>? mediaStoreId,
    Expression<String>? uri,
    Expression<String>? path,
    Expression<String>? folder,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? album,
    Expression<int>? albumId,
    Expression<int>? durationMs,
    Expression<int>? size,
    Expression<String>? mime,
    Expression<int>? dateAdded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (mediaStoreId != null) 'media_store_id': mediaStoreId,
      if (uri != null) 'uri': uri,
      if (path != null) 'path': path,
      if (folder != null) 'folder': folder,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (albumId != null) 'album_id': albumId,
      if (durationMs != null) 'duration_ms': durationMs,
      if (size != null) 'size': size,
      if (mime != null) 'mime': mime,
      if (dateAdded != null) 'date_added': dateAdded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DbTracksCompanion copyWith({
    Value<String>? key,
    Value<int>? mediaStoreId,
    Value<String>? uri,
    Value<String>? path,
    Value<String>? folder,
    Value<String>? title,
    Value<String>? artist,
    Value<String>? album,
    Value<int>? albumId,
    Value<int>? durationMs,
    Value<int>? size,
    Value<String>? mime,
    Value<int>? dateAdded,
    Value<int>? rowid,
  }) {
    return DbTracksCompanion(
      key: key ?? this.key,
      mediaStoreId: mediaStoreId ?? this.mediaStoreId,
      uri: uri ?? this.uri,
      path: path ?? this.path,
      folder: folder ?? this.folder,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      durationMs: durationMs ?? this.durationMs,
      size: size ?? this.size,
      mime: mime ?? this.mime,
      dateAdded: dateAdded ?? this.dateAdded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (mediaStoreId.present) {
      map['media_store_id'] = Variable<int>(mediaStoreId.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (album.present) {
      map['album'] = Variable<String>(album.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<int>(albumId.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (dateAdded.present) {
      map['date_added'] = Variable<int>(dateAdded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbTracksCompanion(')
          ..write('key: $key, ')
          ..write('mediaStoreId: $mediaStoreId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('folder: $folder, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumId: $albumId, ')
          ..write('durationMs: $durationMs, ')
          ..write('size: $size, ')
          ..write('mime: $mime, ')
          ..write('dateAdded: $dateAdded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DbTrackOverridesTable extends DbTrackOverrides
    with TableInfo<$DbTrackOverridesTable, DbTrackOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbTrackOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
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
  static const VerificationMeta _albumMeta = const VerificationMeta('album');
  @override
  late final GeneratedColumn<String> album = GeneratedColumn<String>(
    'album',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lyricsMeta = const VerificationMeta('lyrics');
  @override
  late final GeneratedColumn<String> lyrics = GeneratedColumn<String>(
    'lyrics',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bgMediaPathMeta = const VerificationMeta(
    'bgMediaPath',
  );
  @override
  late final GeneratedColumn<String> bgMediaPath = GeneratedColumn<String>(
    'bg_media_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bgFitMeta = const VerificationMeta('bgFit');
  @override
  late final GeneratedColumn<String> bgFit = GeneratedColumn<String>(
    'bg_fit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    trackKey,
    title,
    artist,
    album,
    coverPath,
    lyrics,
    bgMediaPath,
    bgFit,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_track_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbTrackOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('album')) {
      context.handle(
        _albumMeta,
        album.isAcceptableOrUnknown(data['album']!, _albumMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('lyrics')) {
      context.handle(
        _lyricsMeta,
        lyrics.isAcceptableOrUnknown(data['lyrics']!, _lyricsMeta),
      );
    }
    if (data.containsKey('bg_media_path')) {
      context.handle(
        _bgMediaPathMeta,
        bgMediaPath.isAcceptableOrUnknown(
          data['bg_media_path']!,
          _bgMediaPathMeta,
        ),
      );
    }
    if (data.containsKey('bg_fit')) {
      context.handle(
        _bgFitMeta,
        bgFit.isAcceptableOrUnknown(data['bg_fit']!, _bgFitMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackKey};
  @override
  DbTrackOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbTrackOverride(
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
      album: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album'],
      ),
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      ),
      lyrics: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lyrics'],
      ),
      bgMediaPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bg_media_path'],
      ),
      bgFit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bg_fit'],
      ),
    );
  }

  @override
  $DbTrackOverridesTable createAlias(String alias) {
    return $DbTrackOverridesTable(attachedDatabase, alias);
  }
}

class DbTrackOverride extends DataClass implements Insertable<DbTrackOverride> {
  final String trackKey;
  final String? title;
  final String? artist;
  final String? album;
  final String? coverPath;
  final String? lyrics;
  final String? bgMediaPath;
  final String? bgFit;
  const DbTrackOverride({
    required this.trackKey,
    this.title,
    this.artist,
    this.album,
    this.coverPath,
    this.lyrics,
    this.bgMediaPath,
    this.bgFit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['track_key'] = Variable<String>(trackKey);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    if (!nullToAbsent || album != null) {
      map['album'] = Variable<String>(album);
    }
    if (!nullToAbsent || coverPath != null) {
      map['cover_path'] = Variable<String>(coverPath);
    }
    if (!nullToAbsent || lyrics != null) {
      map['lyrics'] = Variable<String>(lyrics);
    }
    if (!nullToAbsent || bgMediaPath != null) {
      map['bg_media_path'] = Variable<String>(bgMediaPath);
    }
    if (!nullToAbsent || bgFit != null) {
      map['bg_fit'] = Variable<String>(bgFit);
    }
    return map;
  }

  DbTrackOverridesCompanion toCompanion(bool nullToAbsent) {
    return DbTrackOverridesCompanion(
      trackKey: Value(trackKey),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
      album: album == null && nullToAbsent
          ? const Value.absent()
          : Value(album),
      coverPath: coverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPath),
      lyrics: lyrics == null && nullToAbsent
          ? const Value.absent()
          : Value(lyrics),
      bgMediaPath: bgMediaPath == null && nullToAbsent
          ? const Value.absent()
          : Value(bgMediaPath),
      bgFit: bgFit == null && nullToAbsent
          ? const Value.absent()
          : Value(bgFit),
    );
  }

  factory DbTrackOverride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbTrackOverride(
      trackKey: serializer.fromJson<String>(json['trackKey']),
      title: serializer.fromJson<String?>(json['title']),
      artist: serializer.fromJson<String?>(json['artist']),
      album: serializer.fromJson<String?>(json['album']),
      coverPath: serializer.fromJson<String?>(json['coverPath']),
      lyrics: serializer.fromJson<String?>(json['lyrics']),
      bgMediaPath: serializer.fromJson<String?>(json['bgMediaPath']),
      bgFit: serializer.fromJson<String?>(json['bgFit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackKey': serializer.toJson<String>(trackKey),
      'title': serializer.toJson<String?>(title),
      'artist': serializer.toJson<String?>(artist),
      'album': serializer.toJson<String?>(album),
      'coverPath': serializer.toJson<String?>(coverPath),
      'lyrics': serializer.toJson<String?>(lyrics),
      'bgMediaPath': serializer.toJson<String?>(bgMediaPath),
      'bgFit': serializer.toJson<String?>(bgFit),
    };
  }

  DbTrackOverride copyWith({
    String? trackKey,
    Value<String?> title = const Value.absent(),
    Value<String?> artist = const Value.absent(),
    Value<String?> album = const Value.absent(),
    Value<String?> coverPath = const Value.absent(),
    Value<String?> lyrics = const Value.absent(),
    Value<String?> bgMediaPath = const Value.absent(),
    Value<String?> bgFit = const Value.absent(),
  }) => DbTrackOverride(
    trackKey: trackKey ?? this.trackKey,
    title: title.present ? title.value : this.title,
    artist: artist.present ? artist.value : this.artist,
    album: album.present ? album.value : this.album,
    coverPath: coverPath.present ? coverPath.value : this.coverPath,
    lyrics: lyrics.present ? lyrics.value : this.lyrics,
    bgMediaPath: bgMediaPath.present ? bgMediaPath.value : this.bgMediaPath,
    bgFit: bgFit.present ? bgFit.value : this.bgFit,
  );
  DbTrackOverride copyWithCompanion(DbTrackOverridesCompanion data) {
    return DbTrackOverride(
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      album: data.album.present ? data.album.value : this.album,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      lyrics: data.lyrics.present ? data.lyrics.value : this.lyrics,
      bgMediaPath: data.bgMediaPath.present
          ? data.bgMediaPath.value
          : this.bgMediaPath,
      bgFit: data.bgFit.present ? data.bgFit.value : this.bgFit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbTrackOverride(')
          ..write('trackKey: $trackKey, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('coverPath: $coverPath, ')
          ..write('lyrics: $lyrics, ')
          ..write('bgMediaPath: $bgMediaPath, ')
          ..write('bgFit: $bgFit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    trackKey,
    title,
    artist,
    album,
    coverPath,
    lyrics,
    bgMediaPath,
    bgFit,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbTrackOverride &&
          other.trackKey == this.trackKey &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.album == this.album &&
          other.coverPath == this.coverPath &&
          other.lyrics == this.lyrics &&
          other.bgMediaPath == this.bgMediaPath &&
          other.bgFit == this.bgFit);
}

class DbTrackOverridesCompanion extends UpdateCompanion<DbTrackOverride> {
  final Value<String> trackKey;
  final Value<String?> title;
  final Value<String?> artist;
  final Value<String?> album;
  final Value<String?> coverPath;
  final Value<String?> lyrics;
  final Value<String?> bgMediaPath;
  final Value<String?> bgFit;
  final Value<int> rowid;
  const DbTrackOverridesCompanion({
    this.trackKey = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.lyrics = const Value.absent(),
    this.bgMediaPath = const Value.absent(),
    this.bgFit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DbTrackOverridesCompanion.insert({
    required String trackKey,
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.lyrics = const Value.absent(),
    this.bgMediaPath = const Value.absent(),
    this.bgFit = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : trackKey = Value(trackKey);
  static Insertable<DbTrackOverride> custom({
    Expression<String>? trackKey,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? album,
    Expression<String>? coverPath,
    Expression<String>? lyrics,
    Expression<String>? bgMediaPath,
    Expression<String>? bgFit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (trackKey != null) 'track_key': trackKey,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (coverPath != null) 'cover_path': coverPath,
      if (lyrics != null) 'lyrics': lyrics,
      if (bgMediaPath != null) 'bg_media_path': bgMediaPath,
      if (bgFit != null) 'bg_fit': bgFit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DbTrackOverridesCompanion copyWith({
    Value<String>? trackKey,
    Value<String?>? title,
    Value<String?>? artist,
    Value<String?>? album,
    Value<String?>? coverPath,
    Value<String?>? lyrics,
    Value<String?>? bgMediaPath,
    Value<String?>? bgFit,
    Value<int>? rowid,
  }) {
    return DbTrackOverridesCompanion(
      trackKey: trackKey ?? this.trackKey,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      coverPath: coverPath ?? this.coverPath,
      lyrics: lyrics ?? this.lyrics,
      bgMediaPath: bgMediaPath ?? this.bgMediaPath,
      bgFit: bgFit ?? this.bgFit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (album.present) {
      map['album'] = Variable<String>(album.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (lyrics.present) {
      map['lyrics'] = Variable<String>(lyrics.value);
    }
    if (bgMediaPath.present) {
      map['bg_media_path'] = Variable<String>(bgMediaPath.value);
    }
    if (bgFit.present) {
      map['bg_fit'] = Variable<String>(bgFit.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbTrackOverridesCompanion(')
          ..write('trackKey: $trackKey, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('coverPath: $coverPath, ')
          ..write('lyrics: $lyrics, ')
          ..write('bgMediaPath: $bgMediaPath, ')
          ..write('bgFit: $bgFit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DbPlaylistsTable extends DbPlaylists
    with TableInfo<$DbPlaylistsTable, DbPlaylist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    color,
    coverPath,
    createdAt,
    sortIndex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbPlaylist> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbPlaylist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbPlaylist(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      ),
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
    );
  }

  @override
  $DbPlaylistsTable createAlias(String alias) {
    return $DbPlaylistsTable(attachedDatabase, alias);
  }
}

class DbPlaylist extends DataClass implements Insertable<DbPlaylist> {
  final int id;
  final String name;
  final int? color;
  final String? coverPath;
  final int createdAt;
  final int sortIndex;
  const DbPlaylist({
    required this.id,
    required this.name,
    this.color,
    this.coverPath,
    required this.createdAt,
    required this.sortIndex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<int>(color);
    }
    if (!nullToAbsent || coverPath != null) {
      map['cover_path'] = Variable<String>(coverPath);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['sort_index'] = Variable<int>(sortIndex);
    return map;
  }

  DbPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return DbPlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      coverPath: coverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPath),
      createdAt: Value(createdAt),
      sortIndex: Value(sortIndex),
    );
  }

  factory DbPlaylist.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbPlaylist(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<int?>(json['color']),
      coverPath: serializer.fromJson<String?>(json['coverPath']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<int?>(color),
      'coverPath': serializer.toJson<String?>(coverPath),
      'createdAt': serializer.toJson<int>(createdAt),
      'sortIndex': serializer.toJson<int>(sortIndex),
    };
  }

  DbPlaylist copyWith({
    int? id,
    String? name,
    Value<int?> color = const Value.absent(),
    Value<String?> coverPath = const Value.absent(),
    int? createdAt,
    int? sortIndex,
  }) => DbPlaylist(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color.present ? color.value : this.color,
    coverPath: coverPath.present ? coverPath.value : this.coverPath,
    createdAt: createdAt ?? this.createdAt,
    sortIndex: sortIndex ?? this.sortIndex,
  );
  DbPlaylist copyWithCompanion(DbPlaylistsCompanion data) {
    return DbPlaylist(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbPlaylist(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('coverPath: $coverPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortIndex: $sortIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, color, coverPath, createdAt, sortIndex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbPlaylist &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.coverPath == this.coverPath &&
          other.createdAt == this.createdAt &&
          other.sortIndex == this.sortIndex);
}

class DbPlaylistsCompanion extends UpdateCompanion<DbPlaylist> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> color;
  final Value<String?> coverPath;
  final Value<int> createdAt;
  final Value<int> sortIndex;
  const DbPlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sortIndex = const Value.absent(),
  });
  DbPlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.color = const Value.absent(),
    this.coverPath = const Value.absent(),
    required int createdAt,
    this.sortIndex = const Value.absent(),
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<DbPlaylist> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? color,
    Expression<String>? coverPath,
    Expression<int>? createdAt,
    Expression<int>? sortIndex,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (coverPath != null) 'cover_path': coverPath,
      if (createdAt != null) 'created_at': createdAt,
      if (sortIndex != null) 'sort_index': sortIndex,
    });
  }

  DbPlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? color,
    Value<String?>? coverPath,
    Value<int>? createdAt,
    Value<int>? sortIndex,
  }) {
    return DbPlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      coverPath: coverPath ?? this.coverPath,
      createdAt: createdAt ?? this.createdAt,
      sortIndex: sortIndex ?? this.sortIndex,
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
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbPlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('coverPath: $coverPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortIndex: $sortIndex')
          ..write(')'))
        .toString();
  }
}

class $DbPlaylistEntriesTable extends DbPlaylistEntries
    with TableInfo<$DbPlaylistEntriesTable, DbPlaylistEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbPlaylistEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta(
    'playlistId',
  );
  @override
  late final GeneratedColumn<int> playlistId = GeneratedColumn<int>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, playlistId, trackKey, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_playlist_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbPlaylistEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbPlaylistEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbPlaylistEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}playlist_id'],
      )!,
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $DbPlaylistEntriesTable createAlias(String alias) {
    return $DbPlaylistEntriesTable(attachedDatabase, alias);
  }
}

class DbPlaylistEntry extends DataClass implements Insertable<DbPlaylistEntry> {
  final int id;
  final int playlistId;
  final String trackKey;
  final int position;
  const DbPlaylistEntry({
    required this.id,
    required this.playlistId,
    required this.trackKey,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['playlist_id'] = Variable<int>(playlistId);
    map['track_key'] = Variable<String>(trackKey);
    map['position'] = Variable<int>(position);
    return map;
  }

  DbPlaylistEntriesCompanion toCompanion(bool nullToAbsent) {
    return DbPlaylistEntriesCompanion(
      id: Value(id),
      playlistId: Value(playlistId),
      trackKey: Value(trackKey),
      position: Value(position),
    );
  }

  factory DbPlaylistEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbPlaylistEntry(
      id: serializer.fromJson<int>(json['id']),
      playlistId: serializer.fromJson<int>(json['playlistId']),
      trackKey: serializer.fromJson<String>(json['trackKey']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'playlistId': serializer.toJson<int>(playlistId),
      'trackKey': serializer.toJson<String>(trackKey),
      'position': serializer.toJson<int>(position),
    };
  }

  DbPlaylistEntry copyWith({
    int? id,
    int? playlistId,
    String? trackKey,
    int? position,
  }) => DbPlaylistEntry(
    id: id ?? this.id,
    playlistId: playlistId ?? this.playlistId,
    trackKey: trackKey ?? this.trackKey,
    position: position ?? this.position,
  );
  DbPlaylistEntry copyWithCompanion(DbPlaylistEntriesCompanion data) {
    return DbPlaylistEntry(
      id: data.id.present ? data.id.value : this.id,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbPlaylistEntry(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('trackKey: $trackKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, playlistId, trackKey, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbPlaylistEntry &&
          other.id == this.id &&
          other.playlistId == this.playlistId &&
          other.trackKey == this.trackKey &&
          other.position == this.position);
}

class DbPlaylistEntriesCompanion extends UpdateCompanion<DbPlaylistEntry> {
  final Value<int> id;
  final Value<int> playlistId;
  final Value<String> trackKey;
  final Value<int> position;
  const DbPlaylistEntriesCompanion({
    this.id = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.trackKey = const Value.absent(),
    this.position = const Value.absent(),
  });
  DbPlaylistEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int playlistId,
    required String trackKey,
    required int position,
  }) : playlistId = Value(playlistId),
       trackKey = Value(trackKey),
       position = Value(position);
  static Insertable<DbPlaylistEntry> custom({
    Expression<int>? id,
    Expression<int>? playlistId,
    Expression<String>? trackKey,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (playlistId != null) 'playlist_id': playlistId,
      if (trackKey != null) 'track_key': trackKey,
      if (position != null) 'position': position,
    });
  }

  DbPlaylistEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? playlistId,
    Value<String>? trackKey,
    Value<int>? position,
  }) {
    return DbPlaylistEntriesCompanion(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      trackKey: trackKey ?? this.trackKey,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<int>(playlistId.value);
    }
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbPlaylistEntriesCompanion(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('trackKey: $trackKey, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $DbTrackStatsTable extends DbTrackStats
    with TableInfo<$DbTrackStatsTable, DbTrackStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbTrackStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playCountMeta = const VerificationMeta(
    'playCount',
  );
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
    'play_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<int> lastPlayedAt = GeneratedColumn<int>(
    'last_played_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _totalListenMsMeta = const VerificationMeta(
    'totalListenMs',
  );
  @override
  late final GeneratedColumn<int> totalListenMs = GeneratedColumn<int>(
    'total_listen_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    trackKey,
    playCount,
    lastPlayedAt,
    favorite,
    totalListenMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_track_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbTrackStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('play_count')) {
      context.handle(
        _playCountMeta,
        playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta),
      );
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('total_listen_ms')) {
      context.handle(
        _totalListenMsMeta,
        totalListenMs.isAcceptableOrUnknown(
          data['total_listen_ms']!,
          _totalListenMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {trackKey};
  @override
  DbTrackStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbTrackStat(
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      playCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_count'],
      )!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_played_at'],
      ),
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      )!,
      totalListenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_listen_ms'],
      )!,
    );
  }

  @override
  $DbTrackStatsTable createAlias(String alias) {
    return $DbTrackStatsTable(attachedDatabase, alias);
  }
}

class DbTrackStat extends DataClass implements Insertable<DbTrackStat> {
  final String trackKey;
  final int playCount;
  final int? lastPlayedAt;
  final bool favorite;
  final int totalListenMs;
  const DbTrackStat({
    required this.trackKey,
    required this.playCount,
    this.lastPlayedAt,
    required this.favorite,
    required this.totalListenMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['track_key'] = Variable<String>(trackKey);
    map['play_count'] = Variable<int>(playCount);
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<int>(lastPlayedAt);
    }
    map['favorite'] = Variable<bool>(favorite);
    map['total_listen_ms'] = Variable<int>(totalListenMs);
    return map;
  }

  DbTrackStatsCompanion toCompanion(bool nullToAbsent) {
    return DbTrackStatsCompanion(
      trackKey: Value(trackKey),
      playCount: Value(playCount),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
      favorite: Value(favorite),
      totalListenMs: Value(totalListenMs),
    );
  }

  factory DbTrackStat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbTrackStat(
      trackKey: serializer.fromJson<String>(json['trackKey']),
      playCount: serializer.fromJson<int>(json['playCount']),
      lastPlayedAt: serializer.fromJson<int?>(json['lastPlayedAt']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      totalListenMs: serializer.fromJson<int>(json['totalListenMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'trackKey': serializer.toJson<String>(trackKey),
      'playCount': serializer.toJson<int>(playCount),
      'lastPlayedAt': serializer.toJson<int?>(lastPlayedAt),
      'favorite': serializer.toJson<bool>(favorite),
      'totalListenMs': serializer.toJson<int>(totalListenMs),
    };
  }

  DbTrackStat copyWith({
    String? trackKey,
    int? playCount,
    Value<int?> lastPlayedAt = const Value.absent(),
    bool? favorite,
    int? totalListenMs,
  }) => DbTrackStat(
    trackKey: trackKey ?? this.trackKey,
    playCount: playCount ?? this.playCount,
    lastPlayedAt: lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
    favorite: favorite ?? this.favorite,
    totalListenMs: totalListenMs ?? this.totalListenMs,
  );
  DbTrackStat copyWithCompanion(DbTrackStatsCompanion data) {
    return DbTrackStat(
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      totalListenMs: data.totalListenMs.present
          ? data.totalListenMs.value
          : this.totalListenMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbTrackStat(')
          ..write('trackKey: $trackKey, ')
          ..write('playCount: $playCount, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('favorite: $favorite, ')
          ..write('totalListenMs: $totalListenMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(trackKey, playCount, lastPlayedAt, favorite, totalListenMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbTrackStat &&
          other.trackKey == this.trackKey &&
          other.playCount == this.playCount &&
          other.lastPlayedAt == this.lastPlayedAt &&
          other.favorite == this.favorite &&
          other.totalListenMs == this.totalListenMs);
}

class DbTrackStatsCompanion extends UpdateCompanion<DbTrackStat> {
  final Value<String> trackKey;
  final Value<int> playCount;
  final Value<int?> lastPlayedAt;
  final Value<bool> favorite;
  final Value<int> totalListenMs;
  final Value<int> rowid;
  const DbTrackStatsCompanion({
    this.trackKey = const Value.absent(),
    this.playCount = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.favorite = const Value.absent(),
    this.totalListenMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DbTrackStatsCompanion.insert({
    required String trackKey,
    this.playCount = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.favorite = const Value.absent(),
    this.totalListenMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : trackKey = Value(trackKey);
  static Insertable<DbTrackStat> custom({
    Expression<String>? trackKey,
    Expression<int>? playCount,
    Expression<int>? lastPlayedAt,
    Expression<bool>? favorite,
    Expression<int>? totalListenMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (trackKey != null) 'track_key': trackKey,
      if (playCount != null) 'play_count': playCount,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
      if (favorite != null) 'favorite': favorite,
      if (totalListenMs != null) 'total_listen_ms': totalListenMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DbTrackStatsCompanion copyWith({
    Value<String>? trackKey,
    Value<int>? playCount,
    Value<int?>? lastPlayedAt,
    Value<bool>? favorite,
    Value<int>? totalListenMs,
    Value<int>? rowid,
  }) {
    return DbTrackStatsCompanion(
      trackKey: trackKey ?? this.trackKey,
      playCount: playCount ?? this.playCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      favorite: favorite ?? this.favorite,
      totalListenMs: totalListenMs ?? this.totalListenMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<int>(lastPlayedAt.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (totalListenMs.present) {
      map['total_listen_ms'] = Variable<int>(totalListenMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbTrackStatsCompanion(')
          ..write('trackKey: $trackKey, ')
          ..write('playCount: $playCount, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('favorite: $favorite, ')
          ..write('totalListenMs: $totalListenMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DbPlayHistoryTable extends DbPlayHistory
    with TableInfo<$DbPlayHistoryTable, DbPlayHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbPlayHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<int> playedAt = GeneratedColumn<int>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listenedMsMeta = const VerificationMeta(
    'listenedMs',
  );
  @override
  late final GeneratedColumn<int> listenedMs = GeneratedColumn<int>(
    'listened_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, trackKey, playedAt, listenedMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_play_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbPlayHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('listened_ms')) {
      context.handle(
        _listenedMsMeta,
        listenedMs.isAcceptableOrUnknown(data['listened_ms']!, _listenedMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbPlayHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbPlayHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}played_at'],
      )!,
      listenedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listened_ms'],
      )!,
    );
  }

  @override
  $DbPlayHistoryTable createAlias(String alias) {
    return $DbPlayHistoryTable(attachedDatabase, alias);
  }
}

class DbPlayHistoryData extends DataClass
    implements Insertable<DbPlayHistoryData> {
  final int id;
  final String trackKey;
  final int playedAt;
  final int listenedMs;
  const DbPlayHistoryData({
    required this.id,
    required this.trackKey,
    required this.playedAt,
    required this.listenedMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['track_key'] = Variable<String>(trackKey);
    map['played_at'] = Variable<int>(playedAt);
    map['listened_ms'] = Variable<int>(listenedMs);
    return map;
  }

  DbPlayHistoryCompanion toCompanion(bool nullToAbsent) {
    return DbPlayHistoryCompanion(
      id: Value(id),
      trackKey: Value(trackKey),
      playedAt: Value(playedAt),
      listenedMs: Value(listenedMs),
    );
  }

  factory DbPlayHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbPlayHistoryData(
      id: serializer.fromJson<int>(json['id']),
      trackKey: serializer.fromJson<String>(json['trackKey']),
      playedAt: serializer.fromJson<int>(json['playedAt']),
      listenedMs: serializer.fromJson<int>(json['listenedMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trackKey': serializer.toJson<String>(trackKey),
      'playedAt': serializer.toJson<int>(playedAt),
      'listenedMs': serializer.toJson<int>(listenedMs),
    };
  }

  DbPlayHistoryData copyWith({
    int? id,
    String? trackKey,
    int? playedAt,
    int? listenedMs,
  }) => DbPlayHistoryData(
    id: id ?? this.id,
    trackKey: trackKey ?? this.trackKey,
    playedAt: playedAt ?? this.playedAt,
    listenedMs: listenedMs ?? this.listenedMs,
  );
  DbPlayHistoryData copyWithCompanion(DbPlayHistoryCompanion data) {
    return DbPlayHistoryData(
      id: data.id.present ? data.id.value : this.id,
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      listenedMs: data.listenedMs.present
          ? data.listenedMs.value
          : this.listenedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbPlayHistoryData(')
          ..write('id: $id, ')
          ..write('trackKey: $trackKey, ')
          ..write('playedAt: $playedAt, ')
          ..write('listenedMs: $listenedMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, trackKey, playedAt, listenedMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbPlayHistoryData &&
          other.id == this.id &&
          other.trackKey == this.trackKey &&
          other.playedAt == this.playedAt &&
          other.listenedMs == this.listenedMs);
}

class DbPlayHistoryCompanion extends UpdateCompanion<DbPlayHistoryData> {
  final Value<int> id;
  final Value<String> trackKey;
  final Value<int> playedAt;
  final Value<int> listenedMs;
  const DbPlayHistoryCompanion({
    this.id = const Value.absent(),
    this.trackKey = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.listenedMs = const Value.absent(),
  });
  DbPlayHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String trackKey,
    required int playedAt,
    this.listenedMs = const Value.absent(),
  }) : trackKey = Value(trackKey),
       playedAt = Value(playedAt);
  static Insertable<DbPlayHistoryData> custom({
    Expression<int>? id,
    Expression<String>? trackKey,
    Expression<int>? playedAt,
    Expression<int>? listenedMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackKey != null) 'track_key': trackKey,
      if (playedAt != null) 'played_at': playedAt,
      if (listenedMs != null) 'listened_ms': listenedMs,
    });
  }

  DbPlayHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? trackKey,
    Value<int>? playedAt,
    Value<int>? listenedMs,
  }) {
    return DbPlayHistoryCompanion(
      id: id ?? this.id,
      trackKey: trackKey ?? this.trackKey,
      playedAt: playedAt ?? this.playedAt,
      listenedMs: listenedMs ?? this.listenedMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<int>(playedAt.value);
    }
    if (listenedMs.present) {
      map['listened_ms'] = Variable<int>(listenedMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbPlayHistoryCompanion(')
          ..write('id: $id, ')
          ..write('trackKey: $trackKey, ')
          ..write('playedAt: $playedAt, ')
          ..write('listenedMs: $listenedMs')
          ..write(')'))
        .toString();
  }
}

class $DbThemePresetsTable extends DbThemePresets
    with TableInfo<$DbThemePresetsTable, DbThemePreset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbThemePresetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, json, isBuiltIn, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_theme_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbThemePreset> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbThemePreset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbThemePreset(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DbThemePresetsTable createAlias(String alias) {
    return $DbThemePresetsTable(attachedDatabase, alias);
  }
}

class DbThemePreset extends DataClass implements Insertable<DbThemePreset> {
  final String id;
  final String name;
  final String json;
  final bool isBuiltIn;
  final int createdAt;
  const DbThemePreset({
    required this.id,
    required this.name,
    required this.json,
    required this.isBuiltIn,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['json'] = Variable<String>(json);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  DbThemePresetsCompanion toCompanion(bool nullToAbsent) {
    return DbThemePresetsCompanion(
      id: Value(id),
      name: Value(name),
      json: Value(json),
      isBuiltIn: Value(isBuiltIn),
      createdAt: Value(createdAt),
    );
  }

  factory DbThemePreset.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbThemePreset(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      json: serializer.fromJson<String>(json['json']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'json': serializer.toJson<String>(json),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  DbThemePreset copyWith({
    String? id,
    String? name,
    String? json,
    bool? isBuiltIn,
    int? createdAt,
  }) => DbThemePreset(
    id: id ?? this.id,
    name: name ?? this.name,
    json: json ?? this.json,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    createdAt: createdAt ?? this.createdAt,
  );
  DbThemePreset copyWithCompanion(DbThemePresetsCompanion data) {
    return DbThemePreset(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      json: data.json.present ? data.json.value : this.json,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbThemePreset(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('json: $json, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, json, isBuiltIn, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbThemePreset &&
          other.id == this.id &&
          other.name == this.name &&
          other.json == this.json &&
          other.isBuiltIn == this.isBuiltIn &&
          other.createdAt == this.createdAt);
}

class DbThemePresetsCompanion extends UpdateCompanion<DbThemePreset> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> json;
  final Value<bool> isBuiltIn;
  final Value<int> createdAt;
  final Value<int> rowid;
  const DbThemePresetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.json = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DbThemePresetsCompanion.insert({
    required String id,
    required String name,
    required String json,
    this.isBuiltIn = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       json = Value(json),
       createdAt = Value(createdAt);
  static Insertable<DbThemePreset> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? json,
    Expression<bool>? isBuiltIn,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (json != null) 'json': json,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DbThemePresetsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? json,
    Value<bool>? isBuiltIn,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return DbThemePresetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      json: json ?? this.json,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbThemePresetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('json: $json, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DbEqPresetsTable extends DbEqPresets
    with TableInfo<$DbEqPresetsTable, DbEqPreset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DbEqPresetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _gainsJsonMeta = const VerificationMeta(
    'gainsJson',
  );
  @override
  late final GeneratedColumn<String> gainsJson = GeneratedColumn<String>(
    'gains_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bassBoostMeta = const VerificationMeta(
    'bassBoost',
  );
  @override
  late final GeneratedColumn<int> bassBoost = GeneratedColumn<int>(
    'bass_boost',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _loudnessMeta = const VerificationMeta(
    'loudness',
  );
  @override
  late final GeneratedColumn<int> loudness = GeneratedColumn<int>(
    'loudness',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _virtualizerMeta = const VerificationMeta(
    'virtualizer',
  );
  @override
  late final GeneratedColumn<int> virtualizer = GeneratedColumn<int>(
    'virtualizer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    gainsJson,
    bassBoost,
    loudness,
    virtualizer,
    isBuiltIn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'db_eq_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbEqPreset> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('gains_json')) {
      context.handle(
        _gainsJsonMeta,
        gainsJson.isAcceptableOrUnknown(data['gains_json']!, _gainsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_gainsJsonMeta);
    }
    if (data.containsKey('bass_boost')) {
      context.handle(
        _bassBoostMeta,
        bassBoost.isAcceptableOrUnknown(data['bass_boost']!, _bassBoostMeta),
      );
    }
    if (data.containsKey('loudness')) {
      context.handle(
        _loudnessMeta,
        loudness.isAcceptableOrUnknown(data['loudness']!, _loudnessMeta),
      );
    }
    if (data.containsKey('virtualizer')) {
      context.handle(
        _virtualizerMeta,
        virtualizer.isAcceptableOrUnknown(
          data['virtualizer']!,
          _virtualizerMeta,
        ),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbEqPreset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbEqPreset(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      gainsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gains_json'],
      )!,
      bassBoost: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bass_boost'],
      )!,
      loudness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loudness'],
      )!,
      virtualizer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}virtualizer'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
    );
  }

  @override
  $DbEqPresetsTable createAlias(String alias) {
    return $DbEqPresetsTable(attachedDatabase, alias);
  }
}

class DbEqPreset extends DataClass implements Insertable<DbEqPreset> {
  final String id;
  final String name;
  final String gainsJson;
  final int bassBoost;
  final int loudness;
  final int virtualizer;
  final bool isBuiltIn;
  const DbEqPreset({
    required this.id,
    required this.name,
    required this.gainsJson,
    required this.bassBoost,
    required this.loudness,
    required this.virtualizer,
    required this.isBuiltIn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['gains_json'] = Variable<String>(gainsJson);
    map['bass_boost'] = Variable<int>(bassBoost);
    map['loudness'] = Variable<int>(loudness);
    map['virtualizer'] = Variable<int>(virtualizer);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    return map;
  }

  DbEqPresetsCompanion toCompanion(bool nullToAbsent) {
    return DbEqPresetsCompanion(
      id: Value(id),
      name: Value(name),
      gainsJson: Value(gainsJson),
      bassBoost: Value(bassBoost),
      loudness: Value(loudness),
      virtualizer: Value(virtualizer),
      isBuiltIn: Value(isBuiltIn),
    );
  }

  factory DbEqPreset.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbEqPreset(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      gainsJson: serializer.fromJson<String>(json['gainsJson']),
      bassBoost: serializer.fromJson<int>(json['bassBoost']),
      loudness: serializer.fromJson<int>(json['loudness']),
      virtualizer: serializer.fromJson<int>(json['virtualizer']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'gainsJson': serializer.toJson<String>(gainsJson),
      'bassBoost': serializer.toJson<int>(bassBoost),
      'loudness': serializer.toJson<int>(loudness),
      'virtualizer': serializer.toJson<int>(virtualizer),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
    };
  }

  DbEqPreset copyWith({
    String? id,
    String? name,
    String? gainsJson,
    int? bassBoost,
    int? loudness,
    int? virtualizer,
    bool? isBuiltIn,
  }) => DbEqPreset(
    id: id ?? this.id,
    name: name ?? this.name,
    gainsJson: gainsJson ?? this.gainsJson,
    bassBoost: bassBoost ?? this.bassBoost,
    loudness: loudness ?? this.loudness,
    virtualizer: virtualizer ?? this.virtualizer,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
  );
  DbEqPreset copyWithCompanion(DbEqPresetsCompanion data) {
    return DbEqPreset(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      gainsJson: data.gainsJson.present ? data.gainsJson.value : this.gainsJson,
      bassBoost: data.bassBoost.present ? data.bassBoost.value : this.bassBoost,
      loudness: data.loudness.present ? data.loudness.value : this.loudness,
      virtualizer: data.virtualizer.present
          ? data.virtualizer.value
          : this.virtualizer,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbEqPreset(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gainsJson: $gainsJson, ')
          ..write('bassBoost: $bassBoost, ')
          ..write('loudness: $loudness, ')
          ..write('virtualizer: $virtualizer, ')
          ..write('isBuiltIn: $isBuiltIn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    gainsJson,
    bassBoost,
    loudness,
    virtualizer,
    isBuiltIn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbEqPreset &&
          other.id == this.id &&
          other.name == this.name &&
          other.gainsJson == this.gainsJson &&
          other.bassBoost == this.bassBoost &&
          other.loudness == this.loudness &&
          other.virtualizer == this.virtualizer &&
          other.isBuiltIn == this.isBuiltIn);
}

class DbEqPresetsCompanion extends UpdateCompanion<DbEqPreset> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> gainsJson;
  final Value<int> bassBoost;
  final Value<int> loudness;
  final Value<int> virtualizer;
  final Value<bool> isBuiltIn;
  final Value<int> rowid;
  const DbEqPresetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.gainsJson = const Value.absent(),
    this.bassBoost = const Value.absent(),
    this.loudness = const Value.absent(),
    this.virtualizer = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DbEqPresetsCompanion.insert({
    required String id,
    required String name,
    required String gainsJson,
    this.bassBoost = const Value.absent(),
    this.loudness = const Value.absent(),
    this.virtualizer = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       gainsJson = Value(gainsJson);
  static Insertable<DbEqPreset> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? gainsJson,
    Expression<int>? bassBoost,
    Expression<int>? loudness,
    Expression<int>? virtualizer,
    Expression<bool>? isBuiltIn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (gainsJson != null) 'gains_json': gainsJson,
      if (bassBoost != null) 'bass_boost': bassBoost,
      if (loudness != null) 'loudness': loudness,
      if (virtualizer != null) 'virtualizer': virtualizer,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DbEqPresetsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? gainsJson,
    Value<int>? bassBoost,
    Value<int>? loudness,
    Value<int>? virtualizer,
    Value<bool>? isBuiltIn,
    Value<int>? rowid,
  }) {
    return DbEqPresetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      gainsJson: gainsJson ?? this.gainsJson,
      bassBoost: bassBoost ?? this.bassBoost,
      loudness: loudness ?? this.loudness,
      virtualizer: virtualizer ?? this.virtualizer,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (gainsJson.present) {
      map['gains_json'] = Variable<String>(gainsJson.value);
    }
    if (bassBoost.present) {
      map['bass_boost'] = Variable<int>(bassBoost.value);
    }
    if (loudness.present) {
      map['loudness'] = Variable<int>(loudness.value);
    }
    if (virtualizer.present) {
      map['virtualizer'] = Variable<int>(virtualizer.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DbEqPresetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gainsJson: $gainsJson, ')
          ..write('bassBoost: $bassBoost, ')
          ..write('loudness: $loudness, ')
          ..write('virtualizer: $virtualizer, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DbTracksTable dbTracks = $DbTracksTable(this);
  late final $DbTrackOverridesTable dbTrackOverrides = $DbTrackOverridesTable(
    this,
  );
  late final $DbPlaylistsTable dbPlaylists = $DbPlaylistsTable(this);
  late final $DbPlaylistEntriesTable dbPlaylistEntries =
      $DbPlaylistEntriesTable(this);
  late final $DbTrackStatsTable dbTrackStats = $DbTrackStatsTable(this);
  late final $DbPlayHistoryTable dbPlayHistory = $DbPlayHistoryTable(this);
  late final $DbThemePresetsTable dbThemePresets = $DbThemePresetsTable(this);
  late final $DbEqPresetsTable dbEqPresets = $DbEqPresetsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    dbTracks,
    dbTrackOverrides,
    dbPlaylists,
    dbPlaylistEntries,
    dbTrackStats,
    dbPlayHistory,
    dbThemePresets,
    dbEqPresets,
  ];
}

typedef $$DbTracksTableCreateCompanionBuilder = DbTracksCompanion Function({
  required String key,
  required int mediaStoreId,
  required String uri,
  required String path,
  required String folder,
  required String title,
  required String artist,
  required String album,
  required int albumId,
  required int durationMs,
  required int size,
  required String mime,
  required int dateAdded,
  Value<int> rowid,
});
typedef $$DbTracksTableUpdateCompanionBuilder = DbTracksCompanion Function({
  Value<String> key,
  Value<int> mediaStoreId,
  Value<String> uri,
  Value<String> path,
  Value<String> folder,
  Value<String> title,
  Value<String> artist,
  Value<String> album,
  Value<int> albumId,
  Value<int> durationMs,
  Value<int> size,
  Value<String> mime,
  Value<int> dateAdded,
  Value<int> rowid,
});

class $$DbTracksTableFilterComposer
    extends Composer<_$AppDatabase, $DbTracksTable> {
  $$DbTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get size => $composableBuilder(
    column: $table.size,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateAdded => $composableBuilder(
    column: $table.dateAdded,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbTracksTableOrderingComposer
    extends Composer<_$AppDatabase, $DbTracksTable> {
  $$DbTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get size => $composableBuilder(
    column: $table.size,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateAdded => $composableBuilder(
    column: $table.dateAdded,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbTracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbTracksTable> {
  $$DbTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get album =>
      $composableBuilder(column: $table.album, builder: (column) => column);

  GeneratedColumn<int> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<int> get dateAdded =>
      $composableBuilder(column: $table.dateAdded, builder: (column) => column);
}

class $$DbTracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbTracksTable,
          DbTrack,
          $$DbTracksTableFilterComposer,
          $$DbTracksTableOrderingComposer,
          $$DbTracksTableAnnotationComposer,
          $$DbTracksTableCreateCompanionBuilder,
          $$DbTracksTableUpdateCompanionBuilder,
          (DbTrack, BaseReferences<_$AppDatabase, $DbTracksTable, DbTrack>),
          DbTrack,
          PrefetchHooks Function()
        > {
  $$DbTracksTableTableManager(_$AppDatabase db, $DbTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<int> mediaStoreId = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> artist = const Value.absent(),
                Value<String> album = const Value.absent(),
                Value<int> albumId = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<String> mime = const Value.absent(),
                Value<int> dateAdded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbTracksCompanion(
                key: key,
                mediaStoreId: mediaStoreId,
                uri: uri,
                path: path,
                folder: folder,
                title: title,
                artist: artist,
                album: album,
                albumId: albumId,
                durationMs: durationMs,
                size: size,
                mime: mime,
                dateAdded: dateAdded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required int mediaStoreId,
                required String uri,
                required String path,
                required String folder,
                required String title,
                required String artist,
                required String album,
                required int albumId,
                required int durationMs,
                required int size,
                required String mime,
                required int dateAdded,
                Value<int> rowid = const Value.absent(),
              }) => DbTracksCompanion.insert(
                key: key,
                mediaStoreId: mediaStoreId,
                uri: uri,
                path: path,
                folder: folder,
                title: title,
                artist: artist,
                album: album,
                albumId: albumId,
                durationMs: durationMs,
                size: size,
                mime: mime,
                dateAdded: dateAdded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbTracksTable, DbTrack>(table),
                  BaseReferences<_$AppDatabase, $DbTracksTable, DbTrack>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbTracksTable,
      DbTrack,
      $$DbTracksTableFilterComposer,
      $$DbTracksTableOrderingComposer,
      $$DbTracksTableAnnotationComposer,
      $$DbTracksTableCreateCompanionBuilder,
      $$DbTracksTableUpdateCompanionBuilder,
      (DbTrack, BaseReferences<_$AppDatabase, $DbTracksTable, DbTrack>),
      DbTrack,
      PrefetchHooks Function()
    >;
typedef $$DbTrackOverridesTableCreateCompanionBuilder =
    DbTrackOverridesCompanion Function({
      required String trackKey,
      Value<String?> title,
      Value<String?> artist,
      Value<String?> album,
      Value<String?> coverPath,
      Value<String?> lyrics,
      Value<String?> bgMediaPath,
      Value<String?> bgFit,
      Value<int> rowid,
    });
typedef $$DbTrackOverridesTableUpdateCompanionBuilder =
    DbTrackOverridesCompanion Function({
      Value<String> trackKey,
      Value<String?> title,
      Value<String?> artist,
      Value<String?> album,
      Value<String?> coverPath,
      Value<String?> lyrics,
      Value<String?> bgMediaPath,
      Value<String?> bgFit,
      Value<int> rowid,
    });

class $$DbTrackOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $DbTrackOverridesTable> {
  $$DbTrackOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lyrics => $composableBuilder(
    column: $table.lyrics,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bgMediaPath => $composableBuilder(
    column: $table.bgMediaPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bgFit => $composableBuilder(
    column: $table.bgFit,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbTrackOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $DbTrackOverridesTable> {
  $$DbTrackOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lyrics => $composableBuilder(
    column: $table.lyrics,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bgMediaPath => $composableBuilder(
    column: $table.bgMediaPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bgFit => $composableBuilder(
    column: $table.bgFit,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbTrackOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbTrackOverridesTable> {
  $$DbTrackOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get album =>
      $composableBuilder(column: $table.album, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<String> get lyrics =>
      $composableBuilder(column: $table.lyrics, builder: (column) => column);

  GeneratedColumn<String> get bgMediaPath => $composableBuilder(
    column: $table.bgMediaPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bgFit =>
      $composableBuilder(column: $table.bgFit, builder: (column) => column);
}

class $$DbTrackOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbTrackOverridesTable,
          DbTrackOverride,
          $$DbTrackOverridesTableFilterComposer,
          $$DbTrackOverridesTableOrderingComposer,
          $$DbTrackOverridesTableAnnotationComposer,
          $$DbTrackOverridesTableCreateCompanionBuilder,
          $$DbTrackOverridesTableUpdateCompanionBuilder,
          (
            DbTrackOverride,
            BaseReferences<
              _$AppDatabase,
              $DbTrackOverridesTable,
              DbTrackOverride
            >,
          ),
          DbTrackOverride,
          PrefetchHooks Function()
        > {
  $$DbTrackOverridesTableTableManager(
    _$AppDatabase db,
    $DbTrackOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbTrackOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbTrackOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbTrackOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> trackKey = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> album = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> lyrics = const Value.absent(),
                Value<String?> bgMediaPath = const Value.absent(),
                Value<String?> bgFit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbTrackOverridesCompanion(
                trackKey: trackKey,
                title: title,
                artist: artist,
                album: album,
                coverPath: coverPath,
                lyrics: lyrics,
                bgMediaPath: bgMediaPath,
                bgFit: bgFit,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String trackKey,
                Value<String?> title = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> album = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> lyrics = const Value.absent(),
                Value<String?> bgMediaPath = const Value.absent(),
                Value<String?> bgFit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbTrackOverridesCompanion.insert(
                trackKey: trackKey,
                title: title,
                artist: artist,
                album: album,
                coverPath: coverPath,
                lyrics: lyrics,
                bgMediaPath: bgMediaPath,
                bgFit: bgFit,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbTrackOverridesTable, DbTrackOverride>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DbTrackOverridesTable,
                    DbTrackOverride
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbTrackOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbTrackOverridesTable,
      DbTrackOverride,
      $$DbTrackOverridesTableFilterComposer,
      $$DbTrackOverridesTableOrderingComposer,
      $$DbTrackOverridesTableAnnotationComposer,
      $$DbTrackOverridesTableCreateCompanionBuilder,
      $$DbTrackOverridesTableUpdateCompanionBuilder,
      (
        DbTrackOverride,
        BaseReferences<_$AppDatabase, $DbTrackOverridesTable, DbTrackOverride>,
      ),
      DbTrackOverride,
      PrefetchHooks Function()
    >;
typedef $$DbPlaylistsTableCreateCompanionBuilder =
    DbPlaylistsCompanion Function({
      Value<int> id,
      required String name,
      Value<int?> color,
      Value<String?> coverPath,
      required int createdAt,
      Value<int> sortIndex,
    });
typedef $$DbPlaylistsTableUpdateCompanionBuilder =
    DbPlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int?> color,
      Value<String?> coverPath,
      Value<int> createdAt,
      Value<int> sortIndex,
    });

class $$DbPlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $DbPlaylistsTable> {
  $$DbPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbPlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $DbPlaylistsTable> {
  $$DbPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbPlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbPlaylistsTable> {
  $$DbPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);
}

class $$DbPlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbPlaylistsTable,
          DbPlaylist,
          $$DbPlaylistsTableFilterComposer,
          $$DbPlaylistsTableOrderingComposer,
          $$DbPlaylistsTableAnnotationComposer,
          $$DbPlaylistsTableCreateCompanionBuilder,
          $$DbPlaylistsTableUpdateCompanionBuilder,
          (
            DbPlaylist,
            BaseReferences<_$AppDatabase, $DbPlaylistsTable, DbPlaylist>,
          ),
          DbPlaylist,
          PrefetchHooks Function()
        > {
  $$DbPlaylistsTableTableManager(_$AppDatabase db, $DbPlaylistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
              }) => DbPlaylistsCompanion(
                id: id,
                name: name,
                color: color,
                coverPath: coverPath,
                createdAt: createdAt,
                sortIndex: sortIndex,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<int?> color = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                required int createdAt,
                Value<int> sortIndex = const Value.absent(),
              }) => DbPlaylistsCompanion.insert(
                id: id,
                name: name,
                color: color,
                coverPath: coverPath,
                createdAt: createdAt,
                sortIndex: sortIndex,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbPlaylistsTable, DbPlaylist>(table),
                  BaseReferences<_$AppDatabase, $DbPlaylistsTable, DbPlaylist>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbPlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbPlaylistsTable,
      DbPlaylist,
      $$DbPlaylistsTableFilterComposer,
      $$DbPlaylistsTableOrderingComposer,
      $$DbPlaylistsTableAnnotationComposer,
      $$DbPlaylistsTableCreateCompanionBuilder,
      $$DbPlaylistsTableUpdateCompanionBuilder,
      (
        DbPlaylist,
        BaseReferences<_$AppDatabase, $DbPlaylistsTable, DbPlaylist>,
      ),
      DbPlaylist,
      PrefetchHooks Function()
    >;
typedef $$DbPlaylistEntriesTableCreateCompanionBuilder =
    DbPlaylistEntriesCompanion Function({
      Value<int> id,
      required int playlistId,
      required String trackKey,
      required int position,
    });
typedef $$DbPlaylistEntriesTableUpdateCompanionBuilder =
    DbPlaylistEntriesCompanion Function({
      Value<int> id,
      Value<int> playlistId,
      Value<String> trackKey,
      Value<int> position,
    });

class $$DbPlaylistEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DbPlaylistEntriesTable> {
  $$DbPlaylistEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbPlaylistEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DbPlaylistEntriesTable> {
  $$DbPlaylistEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbPlaylistEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbPlaylistEntriesTable> {
  $$DbPlaylistEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$DbPlaylistEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbPlaylistEntriesTable,
          DbPlaylistEntry,
          $$DbPlaylistEntriesTableFilterComposer,
          $$DbPlaylistEntriesTableOrderingComposer,
          $$DbPlaylistEntriesTableAnnotationComposer,
          $$DbPlaylistEntriesTableCreateCompanionBuilder,
          $$DbPlaylistEntriesTableUpdateCompanionBuilder,
          (
            DbPlaylistEntry,
            BaseReferences<
              _$AppDatabase,
              $DbPlaylistEntriesTable,
              DbPlaylistEntry
            >,
          ),
          DbPlaylistEntry,
          PrefetchHooks Function()
        > {
  $$DbPlaylistEntriesTableTableManager(
    _$AppDatabase db,
    $DbPlaylistEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbPlaylistEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbPlaylistEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbPlaylistEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> playlistId = const Value.absent(),
                Value<String> trackKey = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => DbPlaylistEntriesCompanion(
                id: id,
                playlistId: playlistId,
                trackKey: trackKey,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int playlistId,
                required String trackKey,
                required int position,
              }) => DbPlaylistEntriesCompanion.insert(
                id: id,
                playlistId: playlistId,
                trackKey: trackKey,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbPlaylistEntriesTable, DbPlaylistEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DbPlaylistEntriesTable,
                    DbPlaylistEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbPlaylistEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbPlaylistEntriesTable,
      DbPlaylistEntry,
      $$DbPlaylistEntriesTableFilterComposer,
      $$DbPlaylistEntriesTableOrderingComposer,
      $$DbPlaylistEntriesTableAnnotationComposer,
      $$DbPlaylistEntriesTableCreateCompanionBuilder,
      $$DbPlaylistEntriesTableUpdateCompanionBuilder,
      (
        DbPlaylistEntry,
        BaseReferences<_$AppDatabase, $DbPlaylistEntriesTable, DbPlaylistEntry>,
      ),
      DbPlaylistEntry,
      PrefetchHooks Function()
    >;
typedef $$DbTrackStatsTableCreateCompanionBuilder =
    DbTrackStatsCompanion Function({
      required String trackKey,
      Value<int> playCount,
      Value<int?> lastPlayedAt,
      Value<bool> favorite,
      Value<int> totalListenMs,
      Value<int> rowid,
    });
typedef $$DbTrackStatsTableUpdateCompanionBuilder =
    DbTrackStatsCompanion Function({
      Value<String> trackKey,
      Value<int> playCount,
      Value<int?> lastPlayedAt,
      Value<bool> favorite,
      Value<int> totalListenMs,
      Value<int> rowid,
    });

class $$DbTrackStatsTableFilterComposer
    extends Composer<_$AppDatabase, $DbTrackStatsTable> {
  $$DbTrackStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbTrackStatsTableOrderingComposer
    extends Composer<_$AppDatabase, $DbTrackStatsTable> {
  $$DbTrackStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbTrackStatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbTrackStatsTable> {
  $$DbTrackStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);

  GeneratedColumn<int> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => column,
  );
}

class $$DbTrackStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbTrackStatsTable,
          DbTrackStat,
          $$DbTrackStatsTableFilterComposer,
          $$DbTrackStatsTableOrderingComposer,
          $$DbTrackStatsTableAnnotationComposer,
          $$DbTrackStatsTableCreateCompanionBuilder,
          $$DbTrackStatsTableUpdateCompanionBuilder,
          (
            DbTrackStat,
            BaseReferences<_$AppDatabase, $DbTrackStatsTable, DbTrackStat>,
          ),
          DbTrackStat,
          PrefetchHooks Function()
        > {
  $$DbTrackStatsTableTableManager(_$AppDatabase db, $DbTrackStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbTrackStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbTrackStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbTrackStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> trackKey = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int?> lastPlayedAt = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<int> totalListenMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbTrackStatsCompanion(
                trackKey: trackKey,
                playCount: playCount,
                lastPlayedAt: lastPlayedAt,
                favorite: favorite,
                totalListenMs: totalListenMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String trackKey,
                Value<int> playCount = const Value.absent(),
                Value<int?> lastPlayedAt = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<int> totalListenMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbTrackStatsCompanion.insert(
                trackKey: trackKey,
                playCount: playCount,
                lastPlayedAt: lastPlayedAt,
                favorite: favorite,
                totalListenMs: totalListenMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbTrackStatsTable, DbTrackStat>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DbTrackStatsTable,
                    DbTrackStat
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbTrackStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbTrackStatsTable,
      DbTrackStat,
      $$DbTrackStatsTableFilterComposer,
      $$DbTrackStatsTableOrderingComposer,
      $$DbTrackStatsTableAnnotationComposer,
      $$DbTrackStatsTableCreateCompanionBuilder,
      $$DbTrackStatsTableUpdateCompanionBuilder,
      (
        DbTrackStat,
        BaseReferences<_$AppDatabase, $DbTrackStatsTable, DbTrackStat>,
      ),
      DbTrackStat,
      PrefetchHooks Function()
    >;
typedef $$DbPlayHistoryTableCreateCompanionBuilder =
    DbPlayHistoryCompanion Function({
      Value<int> id,
      required String trackKey,
      required int playedAt,
      Value<int> listenedMs,
    });
typedef $$DbPlayHistoryTableUpdateCompanionBuilder =
    DbPlayHistoryCompanion Function({
      Value<int> id,
      Value<String> trackKey,
      Value<int> playedAt,
      Value<int> listenedMs,
    });

class $$DbPlayHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $DbPlayHistoryTable> {
  $$DbPlayHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbPlayHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $DbPlayHistoryTable> {
  $$DbPlayHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbPlayHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbPlayHistoryTable> {
  $$DbPlayHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<int> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => column,
  );
}

class $$DbPlayHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbPlayHistoryTable,
          DbPlayHistoryData,
          $$DbPlayHistoryTableFilterComposer,
          $$DbPlayHistoryTableOrderingComposer,
          $$DbPlayHistoryTableAnnotationComposer,
          $$DbPlayHistoryTableCreateCompanionBuilder,
          $$DbPlayHistoryTableUpdateCompanionBuilder,
          (
            DbPlayHistoryData,
            BaseReferences<
              _$AppDatabase,
              $DbPlayHistoryTable,
              DbPlayHistoryData
            >,
          ),
          DbPlayHistoryData,
          PrefetchHooks Function()
        > {
  $$DbPlayHistoryTableTableManager(_$AppDatabase db, $DbPlayHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbPlayHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbPlayHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbPlayHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> trackKey = const Value.absent(),
                Value<int> playedAt = const Value.absent(),
                Value<int> listenedMs = const Value.absent(),
              }) => DbPlayHistoryCompanion(
                id: id,
                trackKey: trackKey,
                playedAt: playedAt,
                listenedMs: listenedMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String trackKey,
                required int playedAt,
                Value<int> listenedMs = const Value.absent(),
              }) => DbPlayHistoryCompanion.insert(
                id: id,
                trackKey: trackKey,
                playedAt: playedAt,
                listenedMs: listenedMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbPlayHistoryTable, DbPlayHistoryData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DbPlayHistoryTable,
                    DbPlayHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbPlayHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbPlayHistoryTable,
      DbPlayHistoryData,
      $$DbPlayHistoryTableFilterComposer,
      $$DbPlayHistoryTableOrderingComposer,
      $$DbPlayHistoryTableAnnotationComposer,
      $$DbPlayHistoryTableCreateCompanionBuilder,
      $$DbPlayHistoryTableUpdateCompanionBuilder,
      (
        DbPlayHistoryData,
        BaseReferences<_$AppDatabase, $DbPlayHistoryTable, DbPlayHistoryData>,
      ),
      DbPlayHistoryData,
      PrefetchHooks Function()
    >;
typedef $$DbThemePresetsTableCreateCompanionBuilder =
    DbThemePresetsCompanion Function({
      required String id,
      required String name,
      required String json,
      Value<bool> isBuiltIn,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$DbThemePresetsTableUpdateCompanionBuilder =
    DbThemePresetsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> json,
      Value<bool> isBuiltIn,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$DbThemePresetsTableFilterComposer
    extends Composer<_$AppDatabase, $DbThemePresetsTable> {
  $$DbThemePresetsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbThemePresetsTableOrderingComposer
    extends Composer<_$AppDatabase, $DbThemePresetsTable> {
  $$DbThemePresetsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbThemePresetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbThemePresetsTable> {
  $$DbThemePresetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DbThemePresetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbThemePresetsTable,
          DbThemePreset,
          $$DbThemePresetsTableFilterComposer,
          $$DbThemePresetsTableOrderingComposer,
          $$DbThemePresetsTableAnnotationComposer,
          $$DbThemePresetsTableCreateCompanionBuilder,
          $$DbThemePresetsTableUpdateCompanionBuilder,
          (
            DbThemePreset,
            BaseReferences<_$AppDatabase, $DbThemePresetsTable, DbThemePreset>,
          ),
          DbThemePreset,
          PrefetchHooks Function()
        > {
  $$DbThemePresetsTableTableManager(
    _$AppDatabase db,
    $DbThemePresetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbThemePresetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbThemePresetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbThemePresetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbThemePresetsCompanion(
                id: id,
                name: name,
                json: json,
                isBuiltIn: isBuiltIn,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String json,
                Value<bool> isBuiltIn = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DbThemePresetsCompanion.insert(
                id: id,
                name: name,
                json: json,
                isBuiltIn: isBuiltIn,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbThemePresetsTable, DbThemePreset>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DbThemePresetsTable,
                    DbThemePreset
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbThemePresetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbThemePresetsTable,
      DbThemePreset,
      $$DbThemePresetsTableFilterComposer,
      $$DbThemePresetsTableOrderingComposer,
      $$DbThemePresetsTableAnnotationComposer,
      $$DbThemePresetsTableCreateCompanionBuilder,
      $$DbThemePresetsTableUpdateCompanionBuilder,
      (
        DbThemePreset,
        BaseReferences<_$AppDatabase, $DbThemePresetsTable, DbThemePreset>,
      ),
      DbThemePreset,
      PrefetchHooks Function()
    >;
typedef $$DbEqPresetsTableCreateCompanionBuilder =
    DbEqPresetsCompanion Function({
      required String id,
      required String name,
      required String gainsJson,
      Value<int> bassBoost,
      Value<int> loudness,
      Value<int> virtualizer,
      Value<bool> isBuiltIn,
      Value<int> rowid,
    });
typedef $$DbEqPresetsTableUpdateCompanionBuilder =
    DbEqPresetsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> gainsJson,
      Value<int> bassBoost,
      Value<int> loudness,
      Value<int> virtualizer,
      Value<bool> isBuiltIn,
      Value<int> rowid,
    });

class $$DbEqPresetsTableFilterComposer
    extends Composer<_$AppDatabase, $DbEqPresetsTable> {
  $$DbEqPresetsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gainsJson => $composableBuilder(
    column: $table.gainsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bassBoost => $composableBuilder(
    column: $table.bassBoost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loudness => $composableBuilder(
    column: $table.loudness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DbEqPresetsTableOrderingComposer
    extends Composer<_$AppDatabase, $DbEqPresetsTable> {
  $$DbEqPresetsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gainsJson => $composableBuilder(
    column: $table.gainsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bassBoost => $composableBuilder(
    column: $table.bassBoost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loudness => $composableBuilder(
    column: $table.loudness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DbEqPresetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DbEqPresetsTable> {
  $$DbEqPresetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get gainsJson =>
      $composableBuilder(column: $table.gainsJson, builder: (column) => column);

  GeneratedColumn<int> get bassBoost =>
      $composableBuilder(column: $table.bassBoost, builder: (column) => column);

  GeneratedColumn<int> get loudness =>
      $composableBuilder(column: $table.loudness, builder: (column) => column);

  GeneratedColumn<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);
}

class $$DbEqPresetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DbEqPresetsTable,
          DbEqPreset,
          $$DbEqPresetsTableFilterComposer,
          $$DbEqPresetsTableOrderingComposer,
          $$DbEqPresetsTableAnnotationComposer,
          $$DbEqPresetsTableCreateCompanionBuilder,
          $$DbEqPresetsTableUpdateCompanionBuilder,
          (
            DbEqPreset,
            BaseReferences<_$AppDatabase, $DbEqPresetsTable, DbEqPreset>,
          ),
          DbEqPreset,
          PrefetchHooks Function()
        > {
  $$DbEqPresetsTableTableManager(_$AppDatabase db, $DbEqPresetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DbEqPresetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DbEqPresetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DbEqPresetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> gainsJson = const Value.absent(),
                Value<int> bassBoost = const Value.absent(),
                Value<int> loudness = const Value.absent(),
                Value<int> virtualizer = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbEqPresetsCompanion(
                id: id,
                name: name,
                gainsJson: gainsJson,
                bassBoost: bassBoost,
                loudness: loudness,
                virtualizer: virtualizer,
                isBuiltIn: isBuiltIn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String gainsJson,
                Value<int> bassBoost = const Value.absent(),
                Value<int> loudness = const Value.absent(),
                Value<int> virtualizer = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DbEqPresetsCompanion.insert(
                id: id,
                name: name,
                gainsJson: gainsJson,
                bassBoost: bassBoost,
                loudness: loudness,
                virtualizer: virtualizer,
                isBuiltIn: isBuiltIn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DbEqPresetsTable, DbEqPreset>(table),
                  BaseReferences<_$AppDatabase, $DbEqPresetsTable, DbEqPreset>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DbEqPresetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DbEqPresetsTable,
      DbEqPreset,
      $$DbEqPresetsTableFilterComposer,
      $$DbEqPresetsTableOrderingComposer,
      $$DbEqPresetsTableAnnotationComposer,
      $$DbEqPresetsTableCreateCompanionBuilder,
      $$DbEqPresetsTableUpdateCompanionBuilder,
      (
        DbEqPreset,
        BaseReferences<_$AppDatabase, $DbEqPresetsTable, DbEqPreset>,
      ),
      DbEqPreset,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DbTracksTableTableManager get dbTracks =>
      $$DbTracksTableTableManager(_db, _db.dbTracks);
  $$DbTrackOverridesTableTableManager get dbTrackOverrides =>
      $$DbTrackOverridesTableTableManager(_db, _db.dbTrackOverrides);
  $$DbPlaylistsTableTableManager get dbPlaylists =>
      $$DbPlaylistsTableTableManager(_db, _db.dbPlaylists);
  $$DbPlaylistEntriesTableTableManager get dbPlaylistEntries =>
      $$DbPlaylistEntriesTableTableManager(_db, _db.dbPlaylistEntries);
  $$DbTrackStatsTableTableManager get dbTrackStats =>
      $$DbTrackStatsTableTableManager(_db, _db.dbTrackStats);
  $$DbPlayHistoryTableTableManager get dbPlayHistory =>
      $$DbPlayHistoryTableTableManager(_db, _db.dbPlayHistory);
  $$DbThemePresetsTableTableManager get dbThemePresets =>
      $$DbThemePresetsTableTableManager(_db, _db.dbThemePresets);
  $$DbEqPresetsTableTableManager get dbEqPresets =>
      $$DbEqPresetsTableTableManager(_db, _db.dbEqPresets);
}
