import 'dart:async';

import 'package:flutter/foundation.dart';

import '../media/external_media.dart';

enum ExternalMediaAccess {
  /// Not Android (e.g. Windows): there are no other apps' sessions to read.
  unsupported,

  /// Waiting for the first answer from the platform.
  unknown,

  /// The user still has to allow it in the system settings.
  denied,
  granted,
}

/// Follows what other apps play and controls them.
class ExternalMediaService extends ChangeNotifier {
  final ExternalMediaSource _source;
  StreamSubscription<Map<Object?, Object?>>? _sub;

  ExternalMediaAccess _access = ExternalMediaAccess.unknown;
  ExternalTrack? _track;
  String? _artKey;
  Uint8List? _art;

  /// PlaybackState action flags (android.media.session.PlaybackState).
  static const _actionSkipPrevious = 16;
  static const _actionSkipNext = 32;

  ExternalMediaService(this._source);

  ExternalMediaAccess get access => _access;
  ExternalTrack? get track => _track;

  Future<void> start() async {
    if (!await _source.isSupported()) {
      _access = ExternalMediaAccess.unsupported;
      notifyListeners();
      return;
    }
    _sub ??= _source.events.listen(onEvent, onError: (_) {});
  }

  @visibleForTesting
  void onEvent(Map<Object?, Object?> e) {
    _access = e['access'] == true ? ExternalMediaAccess.granted : ExternalMediaAccess.denied;
    final title = e['title'] as String?;
    if (title == null) {
      _track = null;
      notifyListeners();
      return;
    }
    final artKey = e['artKey'] as String?;
    if (artKey != _artKey) {
      _artKey = artKey;
      _art = null;
    }
    if (e['art'] is Uint8List) _art = e['art'] as Uint8List;
    final actions = (e['actions'] as num?)?.toInt() ?? 0;
    final durationMs = (e['durationMs'] as num?)?.toInt() ?? 0;
    _track = ExternalTrack(
      packageName: e['package'] as String? ?? '',
      appName: e['app'] as String? ?? '',
      title: title,
      artist: e['artist'] as String? ?? '',
      album: e['album'] as String? ?? '',
      duration: durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      playing: e['playing'] == true,
      // Some apps don't report actions at all: then offer the buttons anyway.
      canSkipNext: actions == 0 || actions & _actionSkipNext != 0,
      canSkipPrevious: actions == 0 || actions & _actionSkipPrevious != 0,
      art: _art,
      position: Duration(milliseconds: (e['positionMs'] as num?)?.toInt() ?? 0),
      receivedAt: DateTime.now(),
    );
    notifyListeners();
  }

  Future<void> openAccessSettings() => _source.openAccessSettings();

  Future<void> togglePlay() => _command(_track?.playing == true ? 'pause' : 'play');
  Future<void> pause() => _command('pause');
  Future<void> next() => _command('next');
  Future<void> previous() => _command('previous');
  Future<void> seek(Duration to) => _command('seek', positionMs: to.inMilliseconds);

  Future<void> _command(String action, {int? positionMs}) async {
    if (_track == null) return;
    try {
      await _source.command(action, positionMs: positionMs);
    } catch (_) {
      // The other app may have gone away; its next event will tell.
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
