import '../entity/user_entity.dart';

abstract class UserRepository {
  Future<UserEntity?> getCurrentUser();
  Future<UserEntity?> getUserById(String id);
  Future<UserEntity> updateUser(UserEntity user);
  Future<void> addToWatchHistory(String mediaId);
  Future<List<String>> getWatchHistory();
}
