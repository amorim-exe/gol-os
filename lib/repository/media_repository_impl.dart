import '../entity/media_entity.dart';
import '../models/media_model.dart';
import 'media_repository.dart';

class MediaRepositoryImpl implements MediaRepository {
  final List<MediaModel> _localCache = [];

  @override
  Future<List<MediaEntity>> getAllMedia() async {
    // Simulate API call
    await Future.delayed(const Duration(milliseconds: 500));
    return _localCache.map((model) => model.toEntity()).toList();
  }

  @override
  Future<MediaEntity?> getMediaById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    try {
      final model = _localCache.firstWhere((m) => m.id == id);
      return model.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<MediaEntity>> getMediaByCategory(String category) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _localCache
        .where((m) => m.category == category)
        .map((m) => m.toEntity())
        .toList();
  }

  @override
  Future<List<MediaEntity>> getMediaByType(String type) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _localCache
        .where((m) => m.type == type)
        .map((m) => m.toEntity())
        .toList();
  }

  @override
  Future<List<MediaEntity>> searchMedia(String query) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final lowerQuery = query.toLowerCase();
    return _localCache
        .where((m) =>
            m.title.toLowerCase().contains(lowerQuery) ||
            m.description.toLowerCase().contains(lowerQuery) ||
            m.tags.any((tag) => tag.toLowerCase().contains(lowerQuery)))
        .map((m) => m.toEntity())
        .toList();
  }

  @override
  Future<MediaEntity> createMedia(MediaEntity media) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final model = MediaModel.fromEntity(media);
    _localCache.add(model);
    return media;
  }

  @override
  Future<MediaEntity> updateMedia(MediaEntity media) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _localCache.indexWhere((m) => m.id == media.id);
    if (index != -1) {
      _localCache[index] = MediaModel.fromEntity(media);
    }
    return media;
  }

  @override
  Future<void> deleteMedia(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _localCache.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> addToFavorites(String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _localCache.indexWhere((m) => m.id == mediaId);
    if (index != -1) {
      final updated = MediaModel(
        id: _localCache[index].id,
        title: _localCache[index].title,
        description: _localCache[index].description,
        url: _localCache[index].url,
        thumbnailUrl: _localCache[index].thumbnailUrl,
        type: _localCache[index].type,
        duration: _localCache[index].duration,
        fileSize: _localCache[index].fileSize,
        category: _localCache[index].category,
        tags: _localCache[index].tags,
        isFavorite: true,
        viewCount: _localCache[index].viewCount,
        createdAt: _localCache[index].createdAt,
        updatedAt: DateTime.now(),
      );
      _localCache[index] = updated;
    }
  }

  @override
  Future<void> removeFromFavorites(String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _localCache.indexWhere((m) => m.id == mediaId);
    if (index != -1) {
      final updated = MediaModel(
        id: _localCache[index].id,
        title: _localCache[index].title,
        description: _localCache[index].description,
        url: _localCache[index].url,
        thumbnailUrl: _localCache[index].thumbnailUrl,
        type: _localCache[index].type,
        duration: _localCache[index].duration,
        fileSize: _localCache[index].fileSize,
        category: _localCache[index].category,
        tags: _localCache[index].tags,
        isFavorite: false,
        viewCount: _localCache[index].viewCount,
        createdAt: _localCache[index].createdAt,
        updatedAt: DateTime.now(),
      );
      _localCache[index] = updated;
    }
  }

  @override
  Future<List<MediaEntity>> getFavorites() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _localCache
        .where((m) => m.isFavorite)
        .map((m) => m.toEntity())
        .toList();
  }

  @override
  Future<void> incrementViewCount(String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _localCache.indexWhere((m) => m.id == mediaId);
    if (index != -1) {
      final updated = MediaModel(
        id: _localCache[index].id,
        title: _localCache[index].title,
        description: _localCache[index].description,
        url: _localCache[index].url,
        thumbnailUrl: _localCache[index].thumbnailUrl,
        type: _localCache[index].type,
        duration: _localCache[index].duration,
        fileSize: _localCache[index].fileSize,
        category: _localCache[index].category,
        tags: _localCache[index].tags,
        isFavorite: _localCache[index].isFavorite,
        viewCount: _localCache[index].viewCount + 1,
        createdAt: _localCache[index].createdAt,
        updatedAt: DateTime.now(),
      );
      _localCache[index] = updated;
    }
  }
}
