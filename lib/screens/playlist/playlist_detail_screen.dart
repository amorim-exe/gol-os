import 'package:flutter/material.dart';
import 'package:golmulti/service/media_service.dart';
import 'package:golmulti/service/playlist_service.dart';
import '../../service/service_locator.dart';
import '../../entity/playlist_entity.dart';
import '../../entity/media_entity.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final String playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  final PlaylistService _playlistService = ServiceLocator().playlistService;
  final MediaService _mediaService = ServiceLocator().mediaService;
  PlaylistEntity? _playlist;
  List<MediaEntity> _mediaItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlaylist();
  }

  Future<void> _loadPlaylist() async {
    setState(() => _isLoading = true);
    try {
      final playlist = await _playlistService.getPlaylistById(widget.playlistId);
      if (playlist != null) {
        final mediaItems = <MediaEntity>[];
        for (final mediaId in playlist.mediaIds) {
          final media = await _mediaService.getMediaById(mediaId);
          if (media != null) {
            mediaItems.add(media);
          }
        }
        setState(() {
          _playlist = playlist;
          _mediaItems = mediaItems;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddMediaDialog() async {
    final allMedia = await _mediaService.getAllMedia();
    
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Media to Playlist'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: ListView.builder(
            itemCount: allMedia.length,
            itemBuilder: (context, index) {
              final media = allMedia[index];
              final isInPlaylist = _playlist?.mediaIds.contains(media.id) ?? false;
              return CheckboxListTile(
                title: Text(media.title),
                subtitle: Text(media.category),
                value: isInPlaylist,
                onChanged: (bool? value) async {
                  if (value == true) {
                    await _playlistService.addMediaToPlaylist(widget.playlistId, media.id);
                  } else {
                    await _playlistService.removeMediaFromPlaylist(widget.playlistId, media.id);
                  }
                  await _loadPlaylist();
                  Navigator.pop(context);
                  _showAddMediaDialog();
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/');
            }
          },
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/motion-logo.png',
              height: 32,
              errorBuilder: (context, error, stackTrace) {
                return const Text('Motion');
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _playlist?.name ?? 'Playlist',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddMediaDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _playlist == null
              ? const Center(child: Text('Playlist not found'))
              : Row(
                  children: [
                    // Left side - playlist info
                    Container(
                      width: 250,
                      color: Colors.grey[100],
                      child: _buildPlaylistHeader(),
                    ),
                    // Right side - media grid
                    Expanded(
                      child: _mediaItems.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.library_music, size: 64, color: Colors.grey),
                                  SizedBox(height: 16),
                                  Text('No media in playlist'),
                                ],
                              ),
                            )
                          : GridView.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 5,
                                childAspectRatio: 1.2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: _mediaItems.length,
                              padding: const EdgeInsets.all(16),
                              itemBuilder: (context, index) {
                                final media = _mediaItems[index];
                                return Card(
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => Navigator.pushNamed(context, '/media/${media.id}'),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Image.network(
                                            media.thumbnailUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey[300],
                                                child: const Icon(Icons.play_circle_outline, size: 32),
                                              );
                                            },
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(6.0),
                                          child: Text(
                                            media.title,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildPlaylistHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _playlist!.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _playlist!.description,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text('${_mediaItems.length} items'),
        ],
      ),
    );
  }
}
