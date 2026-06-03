import '../entity/playlist_entity.dart';

abstract class PlaylistRepository {
  Future<List<PlaylistEntity>> getAllPlaylists();
  Future<PlaylistEntity?> getPlaylistById(String id);
  Future<PlaylistEntity> createPlaylist(PlaylistEntity playlist);
  Future<PlaylistEntity> updatePlaylist(PlaylistEntity playlist);
  Future<void> deletePlaylist(String id);
  Future<void> addMediaToPlaylist(String playlistId, String mediaId);
  Future<void> removeMediaFromPlaylist(String playlistId, String mediaId);
}
