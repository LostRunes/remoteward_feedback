import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/settings/haptics.dart';
import '../../../data/models/tag.dart';
import '../../lock/owner_gate.dart';
import '../cubit/tags_cubit.dart';
import 'tag_name_dialog.dart';

/// Add, rename, recolour, reorder and delete tags.
class ManageTagsPage extends StatelessWidget {
  const ManageTagsPage({super.key});

  @override
  Widget build(BuildContext context) => const OwnerGate(
    title: 'Tags are managed by the owner',
    description: 'Confirm it’s you to change tags.',
    child: _ManageTagsView(),
  );
}

class _ManageTagsView extends StatelessWidget {
  const _ManageTagsView();

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<TagsCubit>();
    final name = await showTagNameDialog(context);
    if (name != null) await cubit.add(name);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return BlocConsumer<TagsCubit, TagsState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, s) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.message!))),
      builder: (context, s) => Scaffold(
        appBar: AppBar(title: const Text('Tags')),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          onPressed: () => _add(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New tag'),
        ).animate().scale(delay: 200.ms, curve: Curves.easeOutBack),
        body: s.tags.isEmpty
            ? Center(
                child: Text(
                  s.loaded ? 'No tags. Add one with the button below.' : '',
                  style: TextStyle(color: p.muted),
                ),
              )
            : ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                header: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Drag to reorder. The feedback form shows tags in this '
                    'order. Deleting a tag keeps it on past entries.',
                    style: TextStyle(color: p.muted),
                  ),
                ),
                itemCount: s.tags.length,
                buildDefaultDragHandles: false,
                onReorderStart: (_) => Haptics.selectionClick(),
                onReorder: context.read<TagsCubit>().reorder,
                itemBuilder: (context, i) => _TagTile(
                  key: ValueKey(s.tags[i].id),
                  tag: s.tags[i],
                  index: i,
                ),
              ),
      ),
    );
  }
}

class _TagTile extends StatelessWidget {
  const _TagTile({super.key, required this.tag, required this.index});

  final Tag tag;
  final int index;

  Future<void> _rename(BuildContext context) async {
    final cubit = context.read<TagsCubit>();
    final name = await showTagNameDialog(
      context,
      title: 'Rename tag',
      initial: tag.name,
      action: 'Save',
    );
    if (name != null) await cubit.rename(tag, name);
  }

  Future<void> _recolor(BuildContext context) async {
    final cubit = context.read<TagsCubit>();
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Colour for “${tag.name}”',
                style: Theme.of(
                  c,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final (i, color) in tagColors.indexed)
                    GestureDetector(
                          onTap: () => Navigator.pop(c, i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: i == tag.colorIndex
                                    ? AppPalette.of(c).text
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: i == tag.colorIndex
                                ? const Icon(Icons.check_rounded)
                                : null,
                          ),
                        )
                        .animate(delay: (25 * i).ms)
                        .scale(curve: Curves.easeOutBack, duration: 250.ms),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await cubit.recolor(tag, picked);
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<TagsCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete “${tag.name}”?'),
        content: Text(
          tag.usage == 0
              ? 'No entries use this tag.'
              : '${tag.usage} ${tag.usage == 1 ? 'entry keeps' : 'entries keep'} '
                    'this tag, but it won’t be offered for new feedback.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.delete(tag);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.cardAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.radius * 0.6),
          side: p.outlineWidth > 0
              ? BorderSide(color: p.outline, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 4),
          leading: Tooltip(
            message: 'Change colour',
            child: InkResponse(
              onTap: () => _recolor(context),
              radius: 22,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tag.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          title: Text(
            tag.name,
            style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            tag.usage == 0
                ? 'Not used yet'
                : '${tag.usage} ${tag.usage == 1 ? 'entry' : 'entries'}',
            style: TextStyle(color: p.muted),
          ),
          onTap: () => _rename(context),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PopupMenuButton<String>(
                tooltip: 'More',
                icon: Icon(Icons.more_vert_rounded, color: p.muted),
                onSelected: (v) => switch (v) {
                  'rename' => _rename(context),
                  'color' => _recolor(context),
                  _ => _delete(context),
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'color', child: Text('Change colour')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.drag_indicator_rounded, color: p.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
