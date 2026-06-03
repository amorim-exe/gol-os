import '../entity/playlist_entity.dart';
import '../repository/playlist_repository.dart';

class PlaylistService {
  final PlaylistRepository _playlistRepository;

  PlaylistService(this._playlistRepository);

  Future<List<PlaylistEntity>> getAllPlaylists() =>
      _playlistRepository.getAllPlaylists();

  Future<PlaylistEntity?> getPlaylistById(String id) =>
      _playlistRepository.getPlaylistById(id);

  Future<PlaylistEntity> createPlaylist(PlaylistEntity playlist) =>
      _playlistRepository.createPlaylist(playlist);

  Future<PlaylistEntity> updatePlaylist(PlaylistEntity playlist) =>
      _playlistRepository.updatePlaylist(playlist);

  Future<void> deletePlaylist(String id) => _playlistRepository.deletePlaylist(id);

  Future<void> addMediaToPlaylist(String playlistId, String mediaId) =>
      _playlistRepository.addMediaToPlaylist(playlistId, mediaId);

  Future<void> removeMediaFromPlaylist(String playlistId, String mediaId) =>
      _playlistRepository.removeMediaFromPlaylist(playlistId, mediaId);
}
