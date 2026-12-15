import 'base_entity.dart';

/// An audio file imported into the head unit's library.
class TrackEntity extends BaseEntity {
  final String title;
  final String artist;

  /// Absolute path of the copy kept in the app's own storage.
  final String filePath;
  final int fileSize;
  final bool isFavorite;
  final int playCount;

  const TrackEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.title,
    required this.artist,
    required this.filePath,
    this.fileSize = 0,
    this.isFavorite = false,
    this.playCount = 0,
  });

  TrackEntity copyWith({
    String? title,
    String? artist,
    bool? isFavorite,
    int? playCount,
    DateTime? updatedAt,
  }) {
    return TrackEntity(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      title: title ?? this.title,
      artist: artist ?? this.artist,
      filePath: filePath,
      fileSize: fileSize,
      isFavorite: isFavorite ?? this.isFavorite,
      playCount: playCount ?? this.playCount,
    );
  }

  factory TrackEntity.fromJson(Map<String, dynamic> json) => TrackEntity(
    id: json['id'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    title: json['title'] as String,
    artist: json['artist'] as String? ?? '',
    filePath: json['filePath'] as String,
    fileSize: json['fileSize'] as int? ?? 0,
    isFavorite: json['isFavorite'] as bool? ?? false,
    playCount: json['playCount'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'title': title,
    'artist': artist,
    'filePath': filePath,
    'fileSize': fileSize,
    'isFavorite': isFavorite,
    'playCount': playCount,
  };

  @override
  List<Object?> get props => [
    ...super.props,
    title,
    artist,
    filePath,
    fileSize,
    isFavorite,
    playCount,
  ];
}
