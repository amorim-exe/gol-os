import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../entity/track_entity.dart';
import '../../service/library_service.dart';
import '../../service/service_locator.dart';
import '../../service/external_media_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/external_media_setup.dart';
import '../../widgets/mini_player.dart';
import 'track_tile.dart';

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  final _sl = ServiceLocator();
  String _query = '';
  bool _searching = false;
  bool _importing = false;

  Future<void> _import() async {
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: supportedAudioExtensions,
        dialogTitle: 'Escolha as músicas',
      );
      if (picked.isEmpty) return;
      final added = await _sl.library.importFiles([
        for (final f in picked)
          PickedAudio(name: f.name, bytes: f.readAsByteStream(), size: f.lengthSync()),
      ]);
      if (mounted) {
        toast(context, added == 1 ? '1 música adicionada' : '$added músicas adicionadas');
      }
    } catch (e) {
      if (mounted) toast(context, 'Não foi possível importar: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _newPlaylist() async {
    final name = await askText(context, title: 'Nova playlist', confirm: 'Criar');
    if (name == null || name.trim().isEmpty) return;
    final p = await _sl.playlists.create(name);
    if (mounted) Navigator.pushNamed(context, '/playlist', arguments: p.id);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  autofocus: true,
                  style: const TextStyle(fontSize: 22),
                  decoration: const InputDecoration(hintText: 'Buscar música ou artista'),
                  onChanged: (v) => setState(() => _query = v),
                )
              : const Text('Música'),
          actions: [
            // Shortcut to allow the phone's Bluetooth music, until it's allowed.
            ListenableBuilder(
              listenable: _sl.externalMedia,
              builder: (context, _) => _sl.externalMedia.access == ExternalMediaAccess.denied
                  ? IconButton(
                      tooltip: 'Música do celular',
                      icon: const Icon(Icons.bluetooth_audio),
                      onPressed: () => showExternalMediaSetup(context),
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(
              tooltip: _searching ? 'Fechar busca' : 'Buscar',
              icon: Icon(_searching ? Icons.close : Icons.search),
              onPressed: () => setState(() {
                _searching = !_searching;
                _query = '';
              }),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                onPressed: _importing ? null : _import,
                icon: _importing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : const Icon(Icons.add),
                label: const Text('Adicionar'),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Músicas'),
              Tab(text: 'Favoritas'),
              Tab(text: 'Mais tocadas'),
              Tab(text: 'Playlists'),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([_sl.library, _sl.playlists, _sl.player]),
          builder: (context, _) {
            final all = _sl.library.search(_query);
            return TabBarView(
              children: [
                _TrackList(
                  tracks: all,
                  empty: _sl.library.tracks.isEmpty
                      ? 'Nenhuma música ainda.\nToque em "Adicionar" para escolher arquivos do pendrive ou do aparelho.'
                      : 'Nada encontrado.',
                ),
                _TrackList(
                  tracks: all.where((t) => t.isFavorite).toList(),
                  empty: 'Toque no ♥ de uma música para ela aparecer aqui.',
                ),
                _TrackList(
                  tracks: _sl.library.mostPlayed.where(all.contains).toList(),
                  empty: 'As músicas que você mais ouvir aparecem aqui.',
                ),
                _PlaylistList(onCreate: _newPlaylist),
              ],
            );
          },
        ),
        bottomNavigationBar: const SafeArea(child: MiniPlayer()),
      ),
    );
  }
}

class _TrackList extends StatelessWidget {
  final List<TrackEntity> tracks;
  final String empty;

  const _TrackList({required this.tracks, required this.empty});

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) return _EmptyState(message: empty);
    return Column(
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
                onPressed: () {
                  final shuffled = [...tracks]..shuffle();
                  ServiceLocator().player.playQueue(shuffled);
                },
                icon: const Icon(Icons.shuffle),
                label: const Text('Aleatório'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => ServiceLocator().player.playQueue(tracks),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Tocar tudo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: tracks.length,
            itemBuilder: (context, i) => TrackTile(
              track: tracks[i],
              onTap: () => ServiceLocator().player.playQueue(tracks, startIndex: i),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlaylistList extends StatelessWidget {
  final VoidCallback onCreate;

  const _PlaylistList({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    final playlists = sl.playlists.playlists;
    return ListView(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          leading: const Icon(Icons.playlist_add, size: 30, color: G5Theme.accent),
          title: const Text('Nova playlist', style: TextStyle(color: G5Theme.accent)),
          onTap: onCreate,
        ),
        for (final p in playlists)
          ListTile(
            contentPadding: const EdgeInsets.only(left: 24, right: 8),
            leading: const Icon(Icons.queue_music, size: 30),
            title: Text(p.name),
            subtitle: Text('${p.trackIds.length} ${p.trackIds.length == 1 ? 'música' : 'músicas'}'),
            onTap: () => Navigator.pushNamed(context, '/playlist', arguments: p.id),
            trailing: IconButton(
              tooltip: 'Tocar',
              icon: const Icon(Icons.play_circle_fill, size: 40, color: G5Theme.accent),
              onPressed: p.trackIds.isEmpty
                  ? null
                  : () => sl.player.playQueue(sl.library.byIds(p.trackIds)),
            ),
          ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, color: G5Theme.textMuted),
      ),
    ),
  );
}
