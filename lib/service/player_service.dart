import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../entity/track_entity.dart';
import 'library_service.dart';

/// Wraps just_audio with a simple queue the whole app can watch.
class PlayerService extends ChangeNotifier {
  final LibraryService _library;
  AudioPlayer? _player;
  final _subs = <StreamSubscription<dynamic>>[];

  List<TrackEntity> _queue = const [];
  int? _index;
  bool _playing = false;
  bool _shuffle = false;
  LoopMode _loop = LoopMode.off;
  String? _error;

  PlayerService(this._library);

  List<TrackEntity> get queue => _queue;
  TrackEntity? get current => (_index != null && _index! < _queue.length) ? _queue[_index!] : null;
  bool get playing => _playing;
  bool get shuffle => _shuffle;
  LoopMode get loopMode => _loop;
  String? get error => _error;
  bool get hasNext => _player?.hasNext ?? false;
  bool get hasPrevious => _player?.hasPrevious ?? false;

  Stream<Duration> get positionStream => _player?.positionStream ?? const Stream.empty();
  Duration get position => _player?.position ?? Duration.zero;
  Duration? get duration => _player?.duration;

  AudioPlayer get _p {
    final existing = _player;
    if (existing != null) return existing;
    final player = AudioPlayer();
    _subs.add(
      player.playerStateStream.listen((s) {
        final playing = s.playing && s.processingState != ProcessingState.completed;
        if (playing != _playing) {
          _playing = playing;
          notifyListeners();
        }
      }),
    );
    _subs.add(
      player.currentIndexStream.listen((i) {
        if (i == _index) return;
        _index = i;
        final t = current;
        if (t != null) _library.registerPlay(t.id);
        notifyListeners();
      }),
    );
    _subs.add(player.durationStream.listen((_) => notifyListeners()));
    return _player = player;
  }

  /// Replaces the queue with [tracks] and starts at [startIndex].
  Future<void> playQueue(List<TrackEntity> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    _error = null;
    _queue = List.unmodifiable(tracks);
    _index = null; // so the index listener counts the first play
    notifyListeners();
    try {
      await _p.setAudioSources([
        for (final t in tracks) AudioSource.file(t.filePath, tag: t.id),
      ], initialIndex: startIndex);
      unawaited(_p.play());
    } catch (e) {
      _error = 'Não foi possível tocar "${tracks[startIndex].title}".';
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (_player == null || current == null) return;
    _playing ? await _p.pause() : unawaited(_p.play());
  }

  Future<void> next() async {
    if (hasNext) await _p.seekToNext();
  }

  /// Restarts the track when past 3 s, like most car stereos.
  Future<void> previous() async {
    if (_player == null) return;
    if (_p.position > const Duration(seconds: 3) || !hasPrevious) {
      await _p.seek(Duration.zero);
    } else {
      await _p.seekToPrevious();
    }
  }

  Future<void> seek(Duration to) async => _player?.seek(to);

  Future<void> toggleShuffle() async {
    _shuffle = !_shuffle;
    if (_shuffle) await _p.shuffle();
    await _p.setShuffleModeEnabled(_shuffle);
    notifyListeners();
  }

  Future<void> cycleLoop() async {
    _loop = switch (_loop) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _p.setLoopMode(_loop);
    notifyListeners();
  }

  Future<void> stop() async {
    await _player?.stop();
    _queue = const [];
    _index = null;
    _playing = false;
    notifyListeners();
  }

  /// Called when a track is deleted from the library.
  Future<void> forgetTrack(String trackId) async {
    if (_queue.any((t) => t.id == trackId)) await stop();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }
}
