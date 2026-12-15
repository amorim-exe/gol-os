import 'package:just_audio/just_audio.dart' show LoopMode;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    final player = sl.player;
    return Scaffold(
      appBar: AppBar(title: const Text('Tocando agora')),
      body: ListenableBuilder(
        listenable: Listenable.merge([player, sl.library]),
        builder: (context, _) {
          final current = player.current;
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
