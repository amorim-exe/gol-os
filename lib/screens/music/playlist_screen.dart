import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/mini_player.dart';
import 'track_tile.dart';

class PlaylistScreen extends StatelessWidget {
  final String playlistId;

  const PlaylistScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return ListenableBuilder(
      listenable: Listenable.merge([sl.playlists, sl.library, sl.player]),
      builder: (context, _) {
        final playlist = sl.playlists.byId(playlistId);
        if (playlist == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text('Playlist não encontrada', style: TextStyle(fontSize: 20)),
            ),
          );
        }
        final tracks = sl.library.byIds(playlist.trackIds);
        return Scaffold(
          appBar: AppBar(
            title: Text(playlist.name),
            actions: [
              IconButton(
                tooltip: 'Adicionar músicas',
                icon: const Icon(Icons.library_add),
                onPressed: () => _addTracks(context, playlist.trackIds),
              ),
              PopupMenuButton<String>(
                iconSize: 30,
                onSelected: (v) async {
                  if (v == 'rename') {
                    final name = await askText(
                      context,
                      title: 'Renomear playlist',
                      initial: playlist.name,
                    );
                    if (name != null && name.trim().isNotEmpty) {
                      await sl.playlists.rename(playlist.id, name);
                    }
                  } else if (v == 'delete') {
                    final ok = await confirmAction(
                      context,
                      title: 'Apagar a playlist "${playlist.name}"?',
                      message: 'As músicas continuam na biblioteca.',
                      confirm: 'Apagar',
                    );
                    if (ok && context.mounted) {
                      Navigator.pop(context);
                      await sl.playlists.delete(playlist.id);
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Renomear')),
                  PopupMenuItem(value: 'delete', child: Text('Apagar playlist')),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: tracks.isEmpty
              ? Center(
                  child: FilledButton.icon(
                    onPressed: () => _addTracks(context, playlist.trackIds),
                    icon: const Icon(Icons.library_add),
                    label: const Text('Adicionar músicas'),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                      child: Row(
                        children: [
                          Text(
                            '${tracks.length} ${tracks.length == 1 ? 'música' : 'músicas'}',
                            style: const TextStyle(fontSize: 18, color: G5Theme.textMuted),
                          ),
                          const Spacer(),
                          FilledButton.tonalIcon(
                            onPressed: () => sl.player.playQueue([...tracks]..shuffle()),
                            icon: const Icon(Icons.shuffle),
                            label: const Text('Aleatório'),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            onPressed: () => sl.player.playQueue(tracks),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Tocar'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        itemCount: tracks.length,
                        onReorderItem: (a, b) => sl.playlists.moveTrack(playlist.id, a, b),
                        itemBuilder: (context, i) => TrackTile(
                          key: ValueKey(tracks[i].id),
                          track: tracks[i],
                          onTap: () => sl.player.playQueue(tracks, startIndex: i),
                          extraAction: (
                            'Tirar desta playlist',
                            () => sl.playlists.removeTrack(playlist.id, tracks[i].id),
                          ),
                          trailingHandle: ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.drag_handle, size: 30),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: const SafeArea(child: MiniPlayer()),
        );
      },
    );
  }

  Future<void> _addTracks(BuildContext context, List<String> existing) async {
    final sl = ServiceLocator();
    final candidates = sl.library.tracks.where((t) => !existing.contains(t.id)).toList();
    if (candidates.isEmpty) {
      toast(context, 'Todas as músicas da biblioteca já estão nesta playlist.');
      return;
    }
    final selected = <String>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Adicionar músicas'),
          content: SizedBox(
            width: 520,
            height: 400,
            child: ListView(
              children: [
                for (final t in candidates)
                  CheckboxListTile(
                    value: selected.contains(t.id),
                    title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: t.artist.isEmpty ? null : Text(t.artist),
                    onChanged: (v) =>
                        setState(() => v! ? selected.add(t.id) : selected.remove(t.id)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adicionar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    for (final id in selected) {
      await sl.playlists.addTrack(playlistId, id);
    }
  }
}
