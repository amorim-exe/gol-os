import '../entity/user_entity.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String avatarUrl;
  final List<String> favoriteMediaIds;
  final List<String> watchHistory;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.favoriteMediaIds = const [],
    this.watchHistory = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatarUrl'] as String,
      favoriteMediaIds: List<String>.from(json['favoriteMediaIds'] as List? ?? []),
      watchHistory: List<String>.from(json['watchHistory'] as List? ?? []),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'favoriteMediaIds': favoriteMediaIds,
      'watchHistory': watchHistory,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  UserEntity toEntity() {
    return UserEntity(
      id: id,
      name: name,
      email: email,
      avatarUrl: avatarUrl,
      favoriteMediaIds: favoriteMediaIds,
      watchHistory: watchHistory,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      avatarUrl: entity.avatarUrl,
      favoriteMediaIds: entity.favoriteMediaIds,
      watchHistory: entity.watchHistory,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
