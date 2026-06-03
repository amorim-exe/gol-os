import 'base_entity.dart';

class UserEntity extends BaseEntity {
  final String name;
  final String email;
  final String avatarUrl;
  final List<String> favoriteMediaIds;
  final List<String> watchHistory;

  const UserEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.favoriteMediaIds = const [],
    this.watchHistory = const [],
  });

  @override
  List<Object?> get props => [
        ...super.props,
        name,
        email,
        avatarUrl,
        favoriteMediaIds,
        watchHistory,
      ];
}
