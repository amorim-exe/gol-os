import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../service/service_locator.dart';

/// Compact now-playing bar; hidden when nothing is queued.
class MiniPlayer extends StatelessWidget {
  final bool compact;

  const MiniPlayer({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final player = ServiceLocator().player;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final track = player.current;
        if (track == null) return const SizedBox.shrink();
        return Material(
          color: G5Theme.surfaceHigh,
          borderRadius: BorderRadius.circular(compact ? 18 : 0),
          child: InkWell(
            borderRadius: BorderRadius.circular(compact ? 18 : 0),
            onTap: () => Navigator.pushNamed(context, '/now-playing'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.music_note, size: 32, color: G5Theme.accent),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                        if (track.artist.isNotEmpty)
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, color: G5Theme.textMuted),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Anterior',
                    icon: const Icon(Icons.skip_previous),
                    onPressed: player.previous,
                  ),
                  IconButton.filled(
                    tooltip: player.playing ? 'Pausar' : 'Tocar',
                    icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
                    onPressed: player.togglePlay,
                  ),
                  IconButton(
                    tooltip: 'Próxima',
                    icon: const Icon(Icons.skip_next),
                    onPressed: player.hasNext ? player.next : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
