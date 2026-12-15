import '../entity/track_entity.dart';

abstract class TrackRepository {
  List<TrackEntity> getAll();
  TrackEntity? getById(String id);
  Future<void> save(TrackEntity track);
  Future<void> delete(String id);
}
