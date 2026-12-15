import 'package:flutter/foundation.dart';

import '../entity/playlist_entity.dart';
import '../repository/playlist_repository.dart';

class PlaylistService extends ChangeNotifier {
  final PlaylistRepository _repo;
  int _seq = 0;

  PlaylistService(this._repo);

  List<PlaylistEntity> get playlists {
    final list = [..._repo.getAll()];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  PlaylistEntity? byId(String id) => _repo.getById(id);

  Future<PlaylistEntity> create(String name) async {
    final now = DateTime.now();
    final playlist = PlaylistEntity(
      id: '${now.microsecondsSinceEpoch}${_seq++}',
      createdAt: now,
      updatedAt: now,
      name: name.trim(),
    );
    await _repo.save(playlist);
    notifyListeners();
    return playlist;
  }

  Future<void> rename(String id, String name) => _update(id, (p) => p.copyWith(name: name.trim()));

  Future<void> delete(String id) async {
    await _repo.delete(id);
    notifyListeners();
  }

  Future<void> addTrack(String playlistId, String trackId) => _update(
    playlistId,
    (p) => p.trackIds.contains(trackId) ? p : p.copyWith(trackIds: [...p.trackIds, trackId]),
  );

  Future<void> removeTrack(String playlistId, String trackId) => _update(
    playlistId,
    (p) => p.copyWith(trackIds: p.trackIds.where((id) => id != trackId).toList()),
  );

  /// [newIndex] is the final position, after removal (as onReorderItem gives it).
  Future<void> moveTrack(String playlistId, int oldIndex, int newIndex) => _update(playlistId, (p) {
    final ids = [...p.trackIds];
    final id = ids.removeAt(oldIndex);
    ids.insert(newIndex, id);
    return p.copyWith(trackIds: ids);
  });

  /// Drops a deleted track from every playlist.
  Future<void> forgetTrack(String trackId) async {
    for (final p in _repo.getAll()) {
      if (p.trackIds.contains(trackId)) {
        await _repo.save(p.copyWith(trackIds: p.trackIds.where((id) => id != trackId).toList()));
      }
    }
    notifyListeners();
  }

  Future<void> _update(String id, PlaylistEntity Function(PlaylistEntity) change) async {
    final p = _repo.getById(id);
    if (p == null) return;
    await _repo.save(change(p));
    notifyListeners();
  }
}
