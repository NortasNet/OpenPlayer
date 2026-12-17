import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class DbTracks extends Table {
  TextColumn get key => text()();
  IntColumn get mediaStoreId => integer()();
  TextColumn get uri => text()();
  TextColumn get path => text()();
  TextColumn get folder => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get album => text()();
  IntColumn get albumId => integer()();
  IntColumn get durationMs => integer()();
  IntColumn get size => integer()();
  TextColumn get mime => text()();
  IntColumn get dateAdded => integer()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class DbTrackOverrides extends Table {
  TextColumn get trackKey => text()();
  TextColumn get title => text().nullable()();
  TextColumn get artist => text().nullable()();
  TextColumn get album => text().nullable()();
  TextColumn get coverPath => text().nullable()();
  TextColumn get lyrics => text().nullable()();
  TextColumn get bgMediaPath => text().nullable()();
  TextColumn get bgFit => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {trackKey};
}

class DbPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get color => integer().nullable()();
  TextColumn get coverPath => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();
}

class DbPlaylistEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId => integer()();
  TextColumn get trackKey => text()();
  IntColumn get position => integer()();
}

class DbTrackStats extends Table {
  TextColumn get trackKey => text()();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  IntColumn get lastPlayedAt => integer().nullable()();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  IntColumn get totalListenMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {trackKey};
}

class DbPlayHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get trackKey => text()();
  IntColumn get playedAt => integer()();
  IntColumn get listenedMs => integer().withDefault(const Constant(0))();
}

class DbThemePresets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get json => text()();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DbEqPresets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get gainsJson => text()();
  IntColumn get bassBoost => integer().withDefault(const Constant(0))();
  IntColumn get loudness => integer().withDefault(const Constant(0))();
  IntColumn get virtualizer => integer().withDefault(const Constant(0))();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    DbTracks,
    DbTrackOverrides,
    DbPlaylists,
    DbPlaylistEntries,
    DbTrackStats,
    DbPlayHistory,
    DbThemePresets,
    DbEqPresets,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.addColumn(
              dbTrackOverrides,
              dbTrackOverrides.bgMediaPath,
            );
            await migrator.addColumn(
              dbTrackOverrides,
              dbTrackOverrides.bgFit,
            );
          }
          if (from < 3) {
            await migrator.addColumn(
              dbTrackStats,
              dbTrackStats.totalListenMs,
            );
            await migrator.createTable(dbPlayHistory);
          }
        },
      );

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'open_player.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
