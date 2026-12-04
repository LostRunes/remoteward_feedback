import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/di/injection.dart';
import '../../../data/models/feedback_models.dart';
import '../../feedback/view/widgets/media_preview_dialog.dart';
import '../../feedback/view/widgets/media_tile.dart';
import '../bloc/entry_media_cubit.dart';
import '../../tags/cubit/tags_cubit.dart';
import '../../tags/view/tag_chip.dart';

/// Everything about one entry: who reported it, what happened, attachments
/// and the device it was collected on.
class EntryDetailPage extends StatelessWidget {
  const EntryDetailPage({super.key, required this.entry});

  final FeedbackEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final color = tagColorOf(
      context.watch<TagsCubit>().state,
      entry.tags.isEmpty ? '' : entry.tags.first,
    );
    final fg = AppPalette.onColor(color);

    final sections = <Widget>[
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(p.radius),
          border: p.outlineWidth > 0
              ? Border.all(color: p.outline, width: p.outlineWidth)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.tags.join('  ·  ').toUpperCase(),
              style: TextStyle(
                color: fg.withValues(alpha: 0.75),
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              entry.title,
              style: text.headlineSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  DateFormat(
                    'EEEE, d MMM yyyy · HH:mm',
                  ).format(entry.createdAt),
                  style: TextStyle(color: fg),
                ),
              ],
            ),
          ],
        ),
      ),
      _Section(
        title: 'Reported by',
        child: Column(
          children: [
            _InfoRow(icon: Icons.person_outline_rounded, value: entry.userName),
            _InfoRow(
              icon: Icons.alternate_email_rounded,
              value: entry.userEmail,
              copyable: true,
            ),
            _InfoRow(
              icon: Icons.phone_outlined,
              value: '+91 ${entry.userPhone}',
              copyable: true,
            ),
          ],
        ),
      ),
      _Section(
        title: 'What happened',
        child: SelectableText(
          entry.description,
          style: text.bodyLarge?.copyWith(height: 1.45),
        ),
      ),
      if (entry.media.isNotEmpty)
        _Section(
          title: 'Attachments (${entry.media.length})',
          child: BlocProvider(
            create: (_) => getIt<EntryMediaCubit>()..resolve(entry.media),
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final (i, m) in entry.media.indexed)
                  _StoredMediaTile(index: i, media: m),
              ],
            ),
          ),
        ),
      _Section(
        title: 'Device',
        child: Column(
          children: [
            _InfoRow(icon: Icons.smartphone_rounded, value: entry.device.model),
            _InfoRow(
              icon: Icons.android_rounded,
              value: entry.device.osVersion,
            ),
            _InfoRow(
              icon: Icons.info_outline_rounded,
              value: 'App ${entry.device.appVersion}',
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Entry #${entry.id ?? ''}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: sections
            .animate(interval: 70.ms)
            .fadeIn(duration: 300.ms, delay: 150.ms)
            .slideY(begin: 0.08, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: p.muted,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.value,
    this.copyable = false,
  });

  final IconData icon;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: !copyable
          ? null
          : () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('Copied $value')));
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.muted),
            const SizedBox(width: 12),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 15))),
            if (copyable) Icon(Icons.copy_rounded, size: 16, color: p.muted),
          ],
        ),
      ),
    );
  }
}

class _StoredMediaTile extends StatelessWidget {
  const _StoredMediaTile({required this.index, required this.media});

  final int index;
  final MediaAttachment media;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final radius = BorderRadius.circular(p.radius * 0.6);
    return BlocBuilder<EntryMediaCubit, Map<int, String?>>(
      builder: (context, paths) {
        final loaded = paths.containsKey(index);
        final path = paths[index];
        Widget child;
        if (!loaded) {
          child = const Center(
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        } else if (path == null) {
          child = Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.hide_image_outlined, color: p.muted),
                const SizedBox(height: 4),
                Text(
                  'File missing',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ],
            ),
          );
        } else if (media.type == MediaType.image) {
          child = Image.file(
            File(path),
            fit: BoxFit.cover,
            cacheWidth: 300,
            errorBuilder: (_, _, _) =>
                Icon(Icons.broken_image_outlined, color: p.muted),
          );
        } else {
          child = VideoThumb(path: path);
        }
        return Tooltip(
          message: media.displayPath,
          child: GestureDetector(
            onTap: path == null
                ? null
                : () => showMediaPreview(
                    context,
                    PickedMedia(
                      path: path,
                      fileName: media.fileName,
                      type: media.type,
                      sizeBytes: media.sizeBytes,
                    ),
                  ),
            child: ClipRRect(
              borderRadius: radius,
              child: ColoredBox(
                color: p.cardAlt,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: SizedBox.expand(key: ValueKey(path), child: child),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
