import 'base_entity.dart';

class PlaylistEntity extends BaseEntity {
  final String name;
  final List<String> trackIds;

  const PlaylistEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.name,
    this.trackIds = const [],
  });

  PlaylistEntity copyWith({String? name, List<String>? trackIds}) {
    return PlaylistEntity(
      id: id,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      name: name ?? this.name,
      trackIds: trackIds ?? this.trackIds,
    );
  }

  factory PlaylistEntity.fromJson(Map<String, dynamic> json) => PlaylistEntity(
    id: json['id'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    name: json['name'] as String,
    trackIds: List<String>.from(json['trackIds'] as List? ?? const []),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'name': name,
    'trackIds': trackIds,
  };

  @override
  List<Object?> get props => [...super.props, name, trackIds];
}
