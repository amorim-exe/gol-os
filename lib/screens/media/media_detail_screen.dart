import 'package:flutter/material.dart';
import 'package:golmulti/service/media_service.dart';
import '../../service/service_locator.dart';
import '../../entity/media_entity.dart';

class MediaDetailScreen extends StatefulWidget {
  final String mediaId;

  const MediaDetailScreen({super.key, required this.mediaId});

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  final MediaService _mediaService = ServiceLocator().mediaService;
  MediaEntity? _media;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    setState(() => _isLoading = true);
    try {
      final media = await _mediaService.getMediaById(widget.mediaId);
      await _mediaService.incrementViewCount(widget.mediaId);
      setState(() {
        _media = media;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    if (_media != null) {
      await _mediaService.toggleFavorite(_media!.id);
      await _loadMedia();
    }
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
                _media?.title ?? 'Media Details',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (_media != null)
            IconButton(
              icon: Icon(_media!.isFavorite ? Icons.favorite : Icons.favorite_border),
              onPressed: _toggleFavorite,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _media == null
              ? const Center(child: Text('Media not found'))
              : Row(
                  children: [
                    // Left side - thumbnail and player
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          _buildThumbnail(),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: ElevatedButton.icon(
                              onPressed: () => _playMedia(),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Play'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 48),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Right side - details
                    Expanded(
                      flex: 1,
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _media!.title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Chip(label: Text(_media!.category)),
                                  const SizedBox(width: 8),
                                  Chip(label: Text(_media!.type.name)),
                                  const SizedBox(width: 8),
                                  Icon(Icons.visibility, size: 16),
                                  Text('${_media!.viewCount} views'),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _media!.description,
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 8,
                                children: _media!.tags
                                    .map((tag) => Chip(label: Text('#$tag')))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildThumbnail() {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Image.network(
        _media!.thumbnailUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: Colors.grey[300],
            child: const Icon(Icons.play_circle_outline, size: 64),
          );
        },
      ),
    );
  }

  void _playMedia() {
    // TODO: Implement media player
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Media player coming soon')),
    );
  }
}
