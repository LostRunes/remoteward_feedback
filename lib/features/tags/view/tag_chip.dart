import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../data/models/tag.dart';
import '../cubit/tags_cubit.dart';

/// Colour for a tag name: its colour from Settings, or grey if deleted.
Color tagColorOf(TagsState tags, String name) =>
    tags.byName(name)?.color ?? deletedTagColor;

/// Small coloured label used on entry cards and the detail page.
class TagLabel extends StatelessWidget {
  const TagLabel({super.key, required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: ShapeDecoration(
        color: color,
        shape: StadiumBorder(
          side: p.outlineWidth > 0
              ? BorderSide(color: p.outline)
              : BorderSide.none,
        ),
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppPalette.onColor(color),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
