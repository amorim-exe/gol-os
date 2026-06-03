import '../entity/media_entity.dart';
import '../repository/media_repository.dart';

class MediaService {
  final MediaRepository _mediaRepository;

  MediaService(this._mediaRepository);

  Future<List<MediaEntity>> getAllMedia() => _mediaRepository.getAllMedia();

  Future<MediaEntity?> getMediaById(String id) => _mediaRepository.getMediaById(id);

  Future<List<MediaEntity>> getMediaByCategory(String category) =>
      _mediaRepository.getMediaByCategory(category);

  Future<List<MediaEntity>> getMediaByType(String type) =>
      _mediaRepository.getMediaByType(type);

  Future<List<MediaEntity>> searchMedia(String query) =>
      _mediaRepository.searchMedia(query);

  Future<MediaEntity> createMedia(MediaEntity media) =>
      _mediaRepository.createMedia(media);

  Future<MediaEntity> updateMedia(MediaEntity media) =>
      _mediaRepository.updateMedia(media);

  Future<void> deleteMedia(String id) => _mediaRepository.deleteMedia(id);

  Future<void> toggleFavorite(String mediaId) async {
    final media = await _mediaRepository.getMediaById(mediaId);
    if (media != null) {
      if (media.isFavorite) {
        await _mediaRepository.removeFromFavorites(mediaId);
      } else {
        await _mediaRepository.addToFavorites(mediaId);
      }
    }
  }

  Future<List<MediaEntity>> getFavorites() => _mediaRepository.getFavorites();

  Future<void> incrementViewCount(String mediaId) =>
      _mediaRepository.incrementViewCount(mediaId);
}
