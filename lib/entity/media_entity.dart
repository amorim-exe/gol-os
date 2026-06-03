import 'base_entity.dart';

class MediaEntity extends BaseEntity {
  final String title;
  final String description;
  final String url;
  final String thumbnailUrl;
  final MediaType type;
  final int duration;
  final int fileSize;
  final String category;
  final List<String> tags;
  final bool isFavorite;
  final int viewCount;

  const MediaEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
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
  });

  @override
  List<Object?> get props => [
        ...super.props,
        title,
        description,
        url,
        thumbnailUrl,
        type,
        duration,
        fileSize,
        category,
        tags,
        isFavorite,
        viewCount,
      ];
}

enum MediaType {
  video,
  audio,
  image,
  document,
}
