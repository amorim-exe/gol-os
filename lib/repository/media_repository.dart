import '../entity/media_entity.dart';

abstract class MediaRepository {
  Future<List<MediaEntity>> getAllMedia();
  Future<MediaEntity?> getMediaById(String id);
  Future<List<MediaEntity>> getMediaByCategory(String category);
  Future<List<MediaEntity>> getMediaByType(String type);
  Future<List<MediaEntity>> searchMedia(String query);
  Future<MediaEntity> createMedia(MediaEntity media);
  Future<MediaEntity> updateMedia(MediaEntity media);
  Future<void> deleteMedia(String id);
  Future<void> addToFavorites(String mediaId);
  Future<void> removeFromFavorites(String mediaId);
  Future<List<MediaEntity>> getFavorites();
  Future<void> incrementViewCount(String mediaId);
}
