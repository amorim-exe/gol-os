import '../entity/playlist_entity.dart';

abstract class PlaylistRepository {
  List<PlaylistEntity> getAll();
  PlaylistEntity? getById(String id);
  Future<void> save(PlaylistEntity playlist);
  Future<void> delete(String id);
}
