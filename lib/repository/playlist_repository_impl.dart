import '../entity/playlist_entity.dart';
import '../models/playlist_model.dart';
import 'playlist_repository.dart';

class PlaylistRepositoryImpl implements PlaylistRepository {
  final List<PlaylistModel> _localCache = [];

  @override
  Future<List<PlaylistEntity>> getAllPlaylists() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _localCache.map((model) => model.toEntity()).toList();
  }

  @override
  Future<PlaylistEntity?> getPlaylistById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    try {
      final model = _localCache.firstWhere((m) => m.id == id);
      return model.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<PlaylistEntity> createPlaylist(PlaylistEntity playlist) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final model = PlaylistModel.fromEntity(playlist);
    _localCache.add(model);
    return playlist;
  }

  @override
  Future<PlaylistEntity> updatePlaylist(PlaylistEntity playlist) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _localCache.indexWhere((m) => m.id == playlist.id);
    if (index != -1) {
      _localCache[index] = PlaylistModel.fromEntity(playlist);
    }
    return playlist;
  }

  @override
  Future<void> deletePlaylist(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _localCache.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> addMediaToPlaylist(String playlistId, String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _localCache.indexWhere((m) => m.id == playlistId);
    if (index != -1 && !_localCache[index].mediaIds.contains(mediaId)) {
      final updatedMediaIds = [..._localCache[index].mediaIds, mediaId];
      final updated = PlaylistModel(
        id: _localCache[index].id,
        name: _localCache[index].name,
        description: _localCache[index].description,
        coverUrl: _localCache[index].coverUrl,
        mediaIds: updatedMediaIds,
        isPublic: _localCache[index].isPublic,
        createdAt: _localCache[index].createdAt,
        updatedAt: DateTime.now(),
      );
      _localCache[index] = updated;
    }
  }

  @override
  Future<void> removeMediaFromPlaylist(String playlistId, String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _localCache.indexWhere((m) => m.id == playlistId);
    if (index != -1) {
      final updatedMediaIds = _localCache[index].mediaIds.where((id) => id != mediaId).toList();
      final updated = PlaylistModel(
        id: _localCache[index].id,
        name: _localCache[index].name,
        description: _localCache[index].description,
        coverUrl: _localCache[index].coverUrl,
        mediaIds: updatedMediaIds,
        isPublic: _localCache[index].isPublic,
        createdAt: _localCache[index].createdAt,
        updatedAt: DateTime.now(),
      );
      _localCache[index] = updated;
    }
  }
}
