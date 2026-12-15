import 'package:shared_preferences/shared_preferences.dart';

import '../entity/playlist_entity.dart';
import 'json_store.dart';
import 'playlist_repository.dart';

class PlaylistRepositoryImpl implements PlaylistRepository {
  final JsonListStore<PlaylistEntity> _store;
  late List<PlaylistEntity> _cache;

  PlaylistRepositoryImpl(SharedPreferences prefs)
    : _store = JsonListStore(prefs, 'playlists', PlaylistEntity.fromJson, (p) => p.toJson()) {
    _cache = _store.read();
  }

  @override
  List<PlaylistEntity> getAll() => List.unmodifiable(_cache);

  @override
  PlaylistEntity? getById(String id) {
    for (final p in _cache) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<void> save(PlaylistEntity playlist) {
    final i = _cache.indexWhere((p) => p.id == playlist.id);
    if (i == -1) {
      _cache.add(playlist);
    } else {
      _cache[i] = playlist;
    }
    return _store.write(_cache);
  }

  @override
  Future<void> delete(String id) {
    _cache.removeWhere((p) => p.id == id);
    return _store.write(_cache);
  }
}
