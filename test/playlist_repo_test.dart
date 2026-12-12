import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/data/db/app_database.dart';
import 'package:open_player/data/repositories/playlist_repository.dart';

void main() {
  late AppDatabase db;
  late PlaylistRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PlaylistRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('reorderPlaylist updates positions cleanly', () async {
    final pid = await repo.createPlaylist(name: 'Midnight Drive');
    await repo.addTracksToPlaylist(pid, ['k1', 'k2', 'k3', 'k4']);

    // Drag item 0 ('k1') to target index 2 (onReorderItem semantics)
    await repo.reorderPlaylist(pid, 0, 2);
    var entries = await repo.getEntries(pid);
    expect(entries.map((e) => e.trackKey).toList(), ['k2', 'k3', 'k1', 'k4']);
    expect(entries.map((e) => e.position).toList(), [0, 1, 2, 3]);

    // Drag item 3 ('k4') up to index 0
    await repo.reorderPlaylist(pid, 3, 0);
    entries = await repo.getEntries(pid);
    expect(entries.map((e) => e.trackKey).toList(), ['k4', 'k2', 'k3', 'k1']);
    expect(entries.map((e) => e.position).toList(), [0, 1, 2, 3]);
  });

  test('removeEntry re-indexes remaining positions', () async {
    final pid = await repo.createPlaylist(name: 'Test');
    await repo.addTracksToPlaylist(pid, ['a', 'b', 'c']);
    final initial = await repo.getEntries(pid);

    await repo.removeEntry(pid, initial[1].id);
    final after = await repo.getEntries(pid);
    expect(after.map((e) => e.trackKey).toList(), ['a', 'c']);
    expect(after.map((e) => e.position).toList(), [0, 1]);
  });
}
