import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/settings/haptics.dart';
import '../../../../app/widgets/pill_action_button.dart';
import '../../../../core/services/media_picker_service.dart';
import '../../../auth/bloc/auth_bloc.dart';
import '../../bloc/feedback_flow_bloc.dart';
import '../widgets/media_preview_dialog.dart';
import '../widgets/media_tile.dart';
import '../widgets/step_scaffold.dart';

class MediaStep extends StatelessWidget {
  const MediaStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return BlocBuilder<FeedbackFlowBloc, FeedbackFlowState>(
      buildWhen: (a, b) => a.media != b.media || a.status != b.status,
      builder: (context, state) {
        final saving = state.status == SubmitStatus.saving;
        final full = state.media.length >= FeedbackFlowBloc.maxFiles;
        return StepScaffold(
          action: PillActionButton(
            label: saving
                ? 'Saving…'
                : state.media.isEmpty
                ? 'Submit without media'
                : 'Submit feedback',
            icon: Icons.send_rounded,
            loading: saving,
            onPressed: () {
              final auth = context.read<AuthBloc>().state;
              if (auth is Authenticated) {
                context.read<FeedbackFlowBloc>().add(
                  FeedbackSubmitted(auth.owner.uid),
                );
              }
            },
          ),
          footnote: Text(
            'Files are copied to Downloads/RemoteWardFeedback/media.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Attachments',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  _CountPill(
                    count: state.media.length,
                    max: FeedbackFlowBloc.maxFiles,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final m in state.media)
                    MediaTile(
                          key: ValueKey(m.path),
                          media: m,
                          onOpen: () => showMediaPreview(context, m),
                          onRemove: () {
                            Haptics.lightImpact();
                            context.read<FeedbackFlowBloc>().add(
                              MediaRemoved(m),
                            );
                          },
                        )
                        .animate()
                        .fadeIn(duration: 250.ms)
                        .scaleXY(begin: 0.6, curve: Curves.easeOutBack),
                  if (!full)
                    _AddTile(
                      pulse: state.media.isEmpty,
                      onTap: saving ? null : () => _chooseSource(context),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const _TipsCard()
                  .animate()
                  .fadeIn(delay: 300.ms, duration: 400.ms)
                  .slideY(begin: 0.2),
            ],
          ),
        );
      },
    );
  }

  Future<void> _chooseSource(BuildContext context) async {
    final source = await showModalBottomSheet<MediaSource>(
      context: context,
      builder: (_) => const _SourceSheet(),
    );
    if (source != null && context.mounted) {
      context.read<FeedbackFlowBloc>().add(MediaPickRequested(source));
    }
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.max});

  final int count;
  final int max;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: count == max ? p.accent : p.cardAlt,
        shape: const StadiumBorder(),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Text(
          '$count / $max',
          key: ValueKey(count),
          style: TextStyle(
            color: count == max ? p.onAccent : p.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.pulse, required this.onTap});

  final bool pulse;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget icon = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
      child: Icon(Icons.add_rounded, color: p.onAccent),
    );
    if (pulse) {
      icon = icon
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(end: 1.12, duration: 800.ms, curve: Curves.easeInOut);
    }
    return Semantics(
      button: true,
      label: 'Add photo or video',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: p.cardAlt,
            borderRadius: BorderRadius.circular(p.radius * 0.7),
            border: Border.all(
              color: p.outlineWidth > 0
                  ? p.outline
                  : p.muted.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 8),
              Text(
                'Add',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = p.highlights[2 % p.highlights.length];
    final fg = AppPalette.onColor(color);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.photo_camera_back_outlined, color: fg)
              .animate(onPlay: (c) => c.repeat())
              .shimmer(duration: 1800.ms, delay: 1200.ms),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'A screenshot or short screen recording makes the bug much '
              'easier to fix. Up to 5 files, 50 MB each.',
              style: TextStyle(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    final options = [
      (
        MediaSource.gallery,
        Icons.photo_library_outlined,
        'Choose from gallery',
        'Photos, screenshots and videos',
      ),
      (
        MediaSource.cameraPhoto,
        Icons.photo_camera_outlined,
        'Take a photo',
        'Use the camera',
      ),
      (
        MediaSource.cameraVideo,
        Icons.videocam_outlined,
        'Record a video',
        'Up to 1 minute',
      ),
    ];
    final p = AppPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, (source, icon, title, subtitle)) in options.indexed)
              ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: p.highlights[i % p.highlights.length],
                      foregroundColor: AppPalette.onColor(
                        p.highlights[i % p.highlights.length],
                      ),
                      child: Icon(icon),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(subtitle, style: TextStyle(color: p.muted)),
                    onTap: () => Navigator.pop(context, source),
                  )
                  .animate(delay: (60 * i).ms)
                  .fadeIn(duration: 250.ms)
                  .slideX(begin: 0.15, curve: Curves.easeOutCubic),
          ],
        ),
      ),
    );
  }
}
