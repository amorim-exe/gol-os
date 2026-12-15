import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../entity/track_entity.dart';
import '../repository/track_repository.dart';

/// An audio file chosen by the user, before it is copied into the library.
class PickedAudio {
  final String name;
  final Stream<List<int>> bytes;
  final int? size;

  const PickedAudio({required this.name, required this.bytes, this.size});
}

const supportedAudioExtensions = ['mp3', 'm4a', 'aac', 'flac', 'wav', 'ogg', 'opus'];

/// The music library: imported tracks and favorites.
///
/// Picked files are copied into the app's own storage, so they keep playing
/// after a reboot even when the picker only granted a temporary content URI.
class LibraryService extends ChangeNotifier {
  final TrackRepository _repo;
  final Future<Directory> Function() _storageDir;
  int _seq = 0;

  LibraryService(this._repo, this._storageDir);

  List<TrackEntity> get tracks {
    final list = [..._repo.getAll()];
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  List<TrackEntity> get favorites => tracks.where((t) => t.isFavorite).toList();

  /// Most played first; only tracks played at least once.
  List<TrackEntity> get mostPlayed {
    final list = tracks.where((t) => t.playCount > 0).toList();
    list.sort((a, b) => b.playCount.compareTo(a.playCount));
    return list;
  }

  TrackEntity? byId(String id) => _repo.getById(id);

  List<TrackEntity> byIds(Iterable<String> ids) =>
      ids.map(_repo.getById).whereType<TrackEntity>().toList();

  List<TrackEntity> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return tracks;
    return tracks
        .where((t) => t.title.toLowerCase().contains(q) || t.artist.toLowerCase().contains(q))
        .toList();
  }

  /// Copies [files] into the library. Returns how many were added.
  Future<int> importFiles(List<PickedAudio> files) async {
    final base = await _storageDir();
    final dir = Directory(p.join(base.path, 'music'));
    await dir.create(recursive: true);

    var added = 0;
    for (final f in files) {
      final ext = p.extension(f.name).replaceFirst('.', '').toLowerCase();
      if (!supportedAudioExtensions.contains(ext)) continue;

      final id = _newId();
      final target = File(p.join(dir.path, '$id.$ext'));
      final sink = target.openWrite();
      try {
        await sink.addStream(f.bytes);
      } finally {
        await sink.close();
      }

      final (artist, title) = parseFileName(f.name);
      final now = DateTime.now();
      await _repo.save(
        TrackEntity(
          id: id,
          createdAt: now,
          updatedAt: now,
          title: title,
          artist: artist,
          filePath: target.path,
          fileSize: f.size ?? await target.length(),
        ),
      );
      added++;
    }
    if (added > 0) notifyListeners();
    return added;
  }

  Future<void> toggleFavorite(String id) async {
    final t = _repo.getById(id);
    if (t == null) return;
    await _repo.save(t.copyWith(isFavorite: !t.isFavorite));
    notifyListeners();
  }

  Future<void> registerPlay(String id) async {
    final t = _repo.getById(id);
    if (t == null) return;
    await _repo.save(t.copyWith(playCount: t.playCount + 1));
    notifyListeners();
  }

  Future<void> rename(String id, {required String title, required String artist}) async {
    final t = _repo.getById(id);
    if (t == null) return;
    await _repo.save(t.copyWith(title: title.trim(), artist: artist.trim()));
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final t = _repo.getById(id);
    if (t == null) return;
    await _repo.delete(id);
    final file = File(t.filePath);
    if (await file.exists()) await file.delete();
    notifyListeners();
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}${_seq++}';

  /// "Artist - Title.mp3" -> (Artist, Title). Without a separator the whole
  /// name is the title and the artist is empty.
  static (String, String) parseFileName(String fileName) {
    var name = p.basenameWithoutExtension(fileName).replaceAll('_', ' ').trim();
    name = name.replaceFirst(RegExp(r'^\d{1,3}\s*[-.]\s*'), ''); // track numbers
    final sep = name.indexOf(' - ');
    if (sep > 0) {
      return (name.substring(0, sep).trim(), name.substring(sep + 3).trim());
    }
    return ('', name);
  }
}
