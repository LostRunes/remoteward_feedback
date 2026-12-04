import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../data/models/feedback_models.dart';

/// Square thumbnail for a picked photo or video, with a remove button.
class MediaTile extends StatelessWidget {
  const MediaTile({
    super.key,
    required this.media,
    required this.onRemove,
    required this.onOpen,
  });

  final PickedMedia media;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final radius = BorderRadius.circular(p.radius * 0.7);
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: onOpen,
          child: ClipRRect(
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(color: p.cardAlt),
              child: media.type == MediaType.image
                  ? Image.file(
                      File(media.path),
                      fit: BoxFit.cover,
                      cacheWidth: 300,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.broken_image_outlined, color: p.muted),
                    )
                  : VideoThumb(path: media.path),
            ),
          ),
        ),
        if (p.outlineWidth > 0)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: p.outline, width: p.outlineWidth),
              ),
            ),
          ),
        Positioned(
          left: 8,
          bottom: 8,
          child: _Badge(
            icon: media.type == MediaType.video
                ? Icons.play_arrow_rounded
                : Icons.image_outlined,
            label: _formatSize(media.sizeBytes),
          ),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
    decoration: BoxDecoration(
      color: Colors.black54,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 2),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
      ],
    ),
  );
}

/// First frame of a video, muted and paused.
class VideoThumb extends StatefulWidget {
  const VideoThumb({super.key, required this.path});

  final String path;

  @override
  State<VideoThumb> createState() => _VideoThumbState();
}

class _VideoThumbState extends State<VideoThumb> {
  late final VideoPlayerController _controller = VideoPlayerController.file(
    File(widget.path),
  );
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller
        .initialize()
        .then((_) async {
          await _controller.setVolume(0);
          if (mounted) setState(() => _ready = true);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    if (!_ready) {
      return Center(child: Icon(Icons.movie_outlined, color: p.muted));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: _controller.value.size.width,
            height: _controller.value.size.height,
            child: VideoPlayer(_controller),
          ),
        ),
        const Center(
          child: CircleAvatar(
            radius: 18,
            backgroundColor: Colors.black45,
            child: Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
