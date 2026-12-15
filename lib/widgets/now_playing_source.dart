import '../service/external_media_service.dart';
import '../service/player_service.dart';

/// Which player the dock and the "Tocando agora" screen follow.
///
/// Gol's own player wins while it has a track and is playing (or nothing else
/// is playing); otherwise whatever another app plays, such as the phone's
/// music over Bluetooth.
bool showsOwnPlayer(PlayerService player, ExternalMediaService external) {
  if (player.current == null) return false;
  final other = external.track;
  return player.playing || other == null || !other.playing;
}
