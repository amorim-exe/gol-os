import '../entity/media_entity.dart';

class MediaModel {
  final String id;
  final String title;
  final String description;
  final String url;
  final String thumbnailUrl;
  final String type;
  final int duration;
  final int fileSize;
  final String category;
  final List<String> tags;
  final bool isFavorite;
  final int viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  MediaModel({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    required this.thumbnailUrl,
    required this.type,
    required this.duration,
    required this.fileSize,
    required this.category,
    required this.tags,
    this.isFavorite = false,
    this.viewCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MediaModel.fromJson(Map<String, dynamic> json) {
    return MediaModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      url: json['url'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String,
      type: json['type'] as String,
      duration: json['duration'] as int,
      fileSize: json['fileSize'] as int,
      category: json['category'] as String,
      tags: List<String>.from(json['tags'] as List),
      isFavorite: json['isFavorite'] as bool? ?? false,
      viewCount: json['viewCount'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'url': url,
      'thumbnailUrl': thumbnailUrl,
      'type': type,
      'duration': duration,
      'fileSize': fileSize,
      'category': category,
      'tags': tags,
      'isFavorite': isFavorite,
      'viewCount': viewCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  MediaEntity toEntity() {
    return MediaEntity(
      id: id,
      title: title,
      description: description,
      url: url,
      thumbnailUrl: thumbnailUrl,
      type: _parseMediaType(type),
      duration: duration,
      fileSize: fileSize,
      category: category,
      tags: tags,
      isFavorite: isFavorite,
      viewCount: viewCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory MediaModel.fromEntity(MediaEntity entity) {
    return MediaModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      url: entity.url,
      thumbnailUrl: entity.thumbnailUrl,
      type: entity.type.name,
      duration: entity.duration,
      fileSize: entity.fileSize,
      category: entity.category,
      tags: entity.tags,
      isFavorite: entity.isFavorite,
      viewCount: entity.viewCount,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  MediaType _parseMediaType(String type) {
    switch (type.toLowerCase()) {
      case 'video':
        return MediaType.video;
      case 'audio':
        return MediaType.audio;
      case 'image':
        return MediaType.image;
      case 'document':
        return MediaType.document;
      default:
        return MediaType.video;
    }
  }
}
