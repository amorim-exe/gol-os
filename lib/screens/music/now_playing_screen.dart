import 'package:just_audio/just_audio.dart' show LoopMode;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../media/external_media.dart';
import '../../service/service_locator.dart';
import '../../widgets/now_playing_source.dart';
import '../../widgets/ticker.dart';

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    final player = sl.player;
    return Scaffold(
      appBar: AppBar(title: const Text('Tocando agora')),
      body: ListenableBuilder(
        listenable: Listenable.merge([player, sl.library, sl.externalMedia]),
        builder: (context, _) {
          final current = player.current;
          if (current == null || !showsOwnPlayer(player, sl.externalMedia)) {
            final other = sl.externalMedia.track;
            if (other != null) return _ExternalNowPlaying(track: other);
          }
          if (current == null) {
            return const Center(child: Text('Nada tocando', style: TextStyle(fontSize: 22)));
          }
          final track = sl.library.byId(current.id) ?? current;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    color: G5Theme.surfaceHigh,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(Icons.music_note, size: 120, color: G5Theme.accent),
                ),
                const SizedBox(width: 48),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              track.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            iconSize: 36,
                            icon: Icon(
                              track.isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: track.isFavorite ? G5Theme.danger : null,
                            ),
                            onPressed: () => sl.library.toggleFavorite(track.id),
                          ),
                        ],
                      ),
                      if (track.artist.isNotEmpty)
                        Text(
                          track.artist,
                          style: const TextStyle(fontSize: 24, color: G5Theme.textMuted),
                        ),
                      if (player.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            player.error!,
                            style: const TextStyle(fontSize: 18, color: G5Theme.danger),
                          ),
                        ),
                      const SizedBox(height: 24),
                      _Progress(),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Aleatório',
                            iconSize: 34,
                            color: player.shuffle ? G5Theme.accent : null,
                            icon: const Icon(Icons.shuffle),
                            onPressed: player.toggleShuffle,
                          ),
                          IconButton(
                            tooltip: 'Anterior',
                            iconSize: 52,
                            icon: const Icon(Icons.skip_previous),
                            onPressed: player.previous,
                          ),
                          IconButton.filled(
                            tooltip: player.playing ? 'Pausar' : 'Tocar',
                            iconSize: 60,
                            style: IconButton.styleFrom(minimumSize: const Size(96, 96)),
                            icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
                            onPressed: player.togglePlay,
                          ),
                          IconButton(
                            tooltip: 'Próxima',
                            iconSize: 52,
                            icon: const Icon(Icons.skip_next),
                            onPressed: player.hasNext ? player.next : null,
                          ),
                          IconButton(
                            tooltip: 'Repetir',
                            iconSize: 34,
                            color: player.loopMode == LoopMode.off ? null : G5Theme.accent,
                            icon: Icon(
                              player.loopMode == LoopMode.one ? Icons.repeat_one : Icons.repeat,
                            ),
                            onPressed: player.cycleLoop,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final player = ServiceLocator().player;
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final total = player.duration ?? Duration.zero;
        var pos = snap.data ?? player.position;
        if (pos > total) pos = total;
        final max = total.inMilliseconds.toDouble();
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              ),
              child: Slider(
                value: max <= 0 ? 0 : pos.inMilliseconds.toDouble().clamp(0, max),
                max: max <= 0 ? 1 : max,
                onChanged: max <= 0 ? null : (v) => player.seek(Duration(milliseconds: v.round())),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(pos),
                    style: const TextStyle(fontSize: 18, color: G5Theme.textMuted),
                  ),
                  Text(
                    formatDuration(total),
                    style: const TextStyle(fontSize: 18, color: G5Theme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Album art when the other app provides it, a generic icon otherwise.
class ExternalArt extends StatelessWidget {
  final ExternalTrack track;
  final double size;

  const ExternalArt({super.key, required this.track, required this.size});

  @override
  Widget build(BuildContext context) {
    final art = track.art;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.13),
      child: Container(
        width: size,
        height: size,
        color: G5Theme.surfaceHigh,
        child: art != null
            ? Image.memory(art, fit: BoxFit.cover, gaplessPlayback: true)
            : Icon(
                track.isBluetooth ? Icons.bluetooth_audio : Icons.music_note,
                size: size * 0.5,
                color: G5Theme.accent,
              ),
      ),
    );
  }
}

/// What another app is playing: the phone over Bluetooth, Spotify...
class _ExternalNowPlaying extends StatelessWidget {
  final ExternalTrack track;

  const _ExternalNowPlaying({required this.track});

  @override
  Widget build(BuildContext context) {
    final media = ServiceLocator().externalMedia;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
      child: Row(
        children: [
          ExternalArt(track: track, size: 220),
          const SizedBox(width: 48),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      track.isBluetooth ? Icons.bluetooth_audio : Icons.apps,
                      size: 18,
                      color: G5Theme.accent,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        track.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, color: G5Theme.accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
                ),
                if (track.artist.isNotEmpty)
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 24, color: G5Theme.textMuted),
                  ),
                const SizedBox(height: 24),
                if (track.duration != null)
                  Ticker(
                    builder: (context) {
                      final total = track.duration!;
                      final pos = track.positionAt(DateTime.now());
                      return Column(
                        children: [
                          Slider(
                            value: pos.inMilliseconds.toDouble().clamp(
                              0,
                              total.inMilliseconds.toDouble(),
                            ),
                            max: total.inMilliseconds.toDouble(),
                            onChanged: (v) => media.seek(Duration(milliseconds: v.round())),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formatDuration(pos),
                                  style: const TextStyle(fontSize: 18, color: G5Theme.textMuted),
                                ),
                                Text(
                                  formatDuration(total),
                                  style: const TextStyle(fontSize: 18, color: G5Theme.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Anterior',
                      iconSize: 52,
                      icon: const Icon(Icons.skip_previous),
                      onPressed: track.canSkipPrevious ? media.previous : null,
                    ),
                    const SizedBox(width: 24),
                    IconButton.filled(
                      tooltip: track.playing ? 'Pausar' : 'Tocar',
                      iconSize: 60,
                      style: IconButton.styleFrom(minimumSize: const Size(96, 96)),
                      icon: Icon(track.playing ? Icons.pause : Icons.play_arrow),
                      onPressed: media.togglePlay,
                    ),
                    const SizedBox(width: 24),
                    IconButton(
                      tooltip: 'Próxima',
                      iconSize: 52,
                      icon: const Icon(Icons.skip_next),
                      onPressed: track.canSkipNext ? media.next : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
