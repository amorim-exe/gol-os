import 'base_entity.dart';

class PlaylistEntity extends BaseEntity {
  final String name;
  final String description;
  final String coverUrl;
  final List<String> mediaIds;
  final bool isPublic;

  const PlaylistEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.name,
    required this.description,
    required this.coverUrl,
    this.mediaIds = const [],
    this.isPublic = false,
  });

  @override
  List<Object?> get props => [
        ...super.props,
        name,
        description,
        coverUrl,
        mediaIds,
        isPublic,
      ];
}
