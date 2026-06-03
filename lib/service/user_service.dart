import '../entity/user_entity.dart';
import '../repository/user_repository.dart';

class UserService {
  final UserRepository _userRepository;

  UserService(this._userRepository);

  Future<UserEntity?> getCurrentUser() => _userRepository.getCurrentUser();

  Future<UserEntity?> getUserById(String id) => _userRepository.getUserById(id);

  Future<UserEntity> updateUser(UserEntity user) => _userRepository.updateUser(user);

  Future<void> addToWatchHistory(String mediaId) =>
      _userRepository.addToWatchHistory(mediaId);

  Future<List<String>> getWatchHistory() => _userRepository.getWatchHistory();
}
