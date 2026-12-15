import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../entity/track_entity.dart';
import '../../service/service_locator.dart';
import '../../widgets/dialogs.dart';

/// One track row with favorite toggle and an actions menu.
class TrackTile extends StatelessWidget {
  final TrackEntity track;
  final VoidCallback onTap;

  /// Extra menu entry, e.g. "remove from this playlist".
  final (String, VoidCallback)? extraAction;
  final Widget? trailingHandle;

  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.extraAction,
    this.trailingHandle,
  });

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    final isCurrent = sl.player.current?.id == track.id;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 24, right: 8),
      leading: Icon(
        isCurrent ? Icons.graphic_eq : Icons.music_note,
        size: 30,
        color: isCurrent ? G5Theme.accent : G5Theme.textMuted,
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: isCurrent ? G5Theme.accent : null),
      ),
      subtitle: track.artist.isEmpty ? null : Text(track.artist, maxLines: 1),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: track.isFavorite ? 'Remover dos favoritos' : 'Favoritar',
            icon: Icon(
              track.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: track.isFavorite ? G5Theme.danger : null,
            ),
            onPressed: () => sl.library.toggleFavorite(track.id),
          ),
          PopupMenuButton<String>(
            iconSize: 30,
            tooltip: 'Opções',
            onSelected: (v) => _onMenu(context, v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'playlist', child: Text('Adicionar à playlist')),
              const PopupMenuItem(value: 'edit', child: Text('Editar nome')),
              if (extraAction != null) PopupMenuItem(value: 'extra', child: Text(extraAction!.$1)),
              const PopupMenuItem(value: 'delete', child: Text('Apagar do aparelho')),
            ],
          ),
          ?trailingHandle,
        ],
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, String action) async {
    final sl = ServiceLocator();
    switch (action) {
      case 'playlist':
        await showAddToPlaylist(context, track.id);
      case 'edit':
        final title = await askText(context, title: 'Título', initial: track.title);
        if (title == null || title.trim().isEmpty || !context.mounted) return;
        final artist = await askText(context, title: 'Artista', initial: track.artist);
        if (artist == null) return;
        await sl.library.rename(track.id, title: title, artist: artist);
      case 'extra':
        extraAction!.$2();
      case 'delete':
        final ok = await confirmAction(
          context,
          title: 'Apagar "${track.title}"?',
          message: 'O arquivo será removido do aparelho e de todas as playlists.',
          confirm: 'Apagar',
        );
        if (!ok) return;
        await sl.player.forgetTrack(track.id);
        await sl.playlists.forgetTrack(track.id);
        await sl.library.delete(track.id);
    }
  }
}

Future<void> showAddToPlaylist(BuildContext context, String trackId) async {
  final playlists = ServiceLocator().playlists;
  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Adicionar à playlist'),
      children: [
        for (final p in playlists.playlists)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            onPressed: () => Navigator.pop(ctx, p.id),
            child: Text(p.name, style: const TextStyle(fontSize: 20)),
          ),
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          onPressed: () => Navigator.pop(ctx, ''),
          child: const Text(
            '+ Nova playlist',
            style: TextStyle(fontSize: 20, color: G5Theme.accent),
          ),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  var playlistId = choice;
  if (playlistId.isEmpty) {
    final name = await askText(context, title: 'Nova playlist', confirm: 'Criar');
    if (name == null || name.trim().isEmpty) return;
    playlistId = (await playlists.create(name)).id;
  }
  await playlists.addTrack(playlistId, trackId);
  if (context.mounted) toast(context, 'Adicionada à playlist');
}
