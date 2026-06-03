import '../entity/user_entity.dart';
import '../models/user_model.dart';
import 'user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  UserModel? _currentUser;

  @override
  Future<UserEntity?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _currentUser?.toEntity();
  }

  @override
  Future<UserEntity?> getUserById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_currentUser?.id == id) {
      return _currentUser?.toEntity();
    }
    return null;
  }

  @override
  Future<UserEntity> updateUser(UserEntity user) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = UserModel.fromEntity(user);
    return user;
  }

  @override
  Future<void> addToWatchHistory(String mediaId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_currentUser != null) {
      final updatedHistory = [mediaId, ..._currentUser!.watchHistory];
      _currentUser = UserModel(
        id: _currentUser!.id,
        name: _currentUser!.name,
        email: _currentUser!.email,
        avatarUrl: _currentUser!.avatarUrl,
        favoriteMediaIds: _currentUser!.favoriteMediaIds,
        watchHistory: updatedHistory,
        createdAt: _currentUser!.createdAt,
        updatedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<List<String>> getWatchHistory() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _currentUser?.watchHistory ?? [];
  }
}
