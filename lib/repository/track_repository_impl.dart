import 'package:shared_preferences/shared_preferences.dart';

import '../entity/track_entity.dart';
import 'json_store.dart';
import 'track_repository.dart';

class TrackRepositoryImpl implements TrackRepository {
  final JsonListStore<TrackEntity> _store;
  late List<TrackEntity> _cache;

  TrackRepositoryImpl(SharedPreferences prefs)
    : _store = JsonListStore(prefs, 'tracks', TrackEntity.fromJson, (t) => t.toJson()) {
    _cache = _store.read();
  }

  @override
  List<TrackEntity> getAll() => List.unmodifiable(_cache);

  @override
  TrackEntity? getById(String id) {
    for (final t in _cache) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<void> save(TrackEntity track) {
    final i = _cache.indexWhere((t) => t.id == track.id);
    if (i == -1) {
      _cache.add(track);
    } else {
      _cache[i] = track;
    }
    return _store.write(_cache);
  }

  @override
  Future<void> delete(String id) {
    _cache.removeWhere((t) => t.id == id);
    return _store.write(_cache);
  }
}
