import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../data/models/feedback_models.dart';
import '../../../tags/cubit/tags_cubit.dart';
import '../../../tags/view/tag_chip.dart';
import '../entry_detail_page.dart';
import 'highlighted_text.dart';

/// One entry in the list. Opens the detail page with a container transform.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.query,
    required this.showDate,
    this.onChanged,
  });

  final FeedbackEntry entry;
  final String query;
  final bool showDate;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final radius = BorderRadius.circular(p.radius * 0.75);
    return OpenContainer(
      transitionDuration: const Duration(milliseconds: 450),
      closedElevation: 0,
      openElevation: 0,
      closedColor: p.card,
      openColor: p.canvas,
      middleColor: p.canvas,
      closedShape: RoundedRectangleBorder(
        borderRadius: radius,
        side: p.outlineWidth > 0
            ? BorderSide(color: p.outline, width: 1.5)
            : BorderSide.none,
      ),
      onClosed: (_) => onChanged?.call(),
      openBuilder: (_, _) => EntryDetailPage(entry: entry),
      closedBuilder: (context, open) => InkWell(
        onTap: open,
        child: _CardBody(entry: entry, query: query, showDate: showDate),
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.entry,
    required this.query,
    required this.showDate,
  });

  final FeedbackEntry entry;
  final String query;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fg = AppPalette.onColor(p.card);
    final muted = fg.withValues(alpha: 0.65);
    final tags = context.watch<TagsCubit>().state;
    final stripe = tagColorOf(tags, entry.tags.isEmpty ? '' : entry.tags.first);
    final mark = p.accent.withValues(alpha: 0.28);
    final time = DateFormat(
      showDate ? 'd MMM, HH:mm' : 'HH:mm',
    ).format(entry.createdAt);
    final images = entry.media.where((m) => m.type == MediaType.image).length;
    final videos = entry.media.length - images;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 6, color: stripe),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final t in entry.tags.take(3))
                              TagLabel(name: t, color: tagColorOf(tags, t)),
                            if (entry.tags.length > 3)
                              Text(
                                '+${entry.tags.length - 3}',
                                style: TextStyle(
                                  color: muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (images > 0) ...[
                        Icon(Icons.image_outlined, size: 16, color: muted),
                        Text(' $images  ', style: TextStyle(color: muted)),
                      ],
                      if (videos > 0) ...[
                        Icon(Icons.videocam_outlined, size: 16, color: muted),
                        Text(' $videos  ', style: TextStyle(color: muted)),
                      ],
                      Text(time, style: TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  HighlightedText(
                    entry.title,
                    query: query,
                    maxLines: 2,
                    highlight: mark,
                    style: TextStyle(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  HighlightedText(
                    entry.description,
                    query: query,
                    maxLines: 2,
                    highlight: mark,
                    style: TextStyle(color: muted, height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 16, color: fg),
                      const SizedBox(width: 4),
                      Flexible(
                        child: HighlightedText(
                          entry.userName,
                          query: query,
                          maxLines: 1,
                          highlight: mark,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.phone_outlined, size: 14, color: muted),
                      const SizedBox(width: 4),
                      HighlightedText(
                        entry.userPhone,
                        query: query,
                        maxLines: 1,
                        highlight: mark,
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
