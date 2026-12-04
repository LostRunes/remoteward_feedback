import 'package:flutter/material.dart';

import '../../../../core/utils/fuzzy_search.dart';

/// [text] with the parts that literally contain a search word highlighted.
/// (Typo matches aren't highlighted, since there is no exact span to mark.)
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    super.key,
    required this.query,
    required this.style,
    required this.highlight,
    this.maxLines,
  });

  final String text;
  final String query;
  final TextStyle? style;
  final Color highlight;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final terms = FuzzySearch.tokens(query).where((t) => t.length >= 2);
    final lower = text.toLowerCase();
    final marks = List<bool>.filled(text.length, false);
    for (final t in terms) {
      for (var i = lower.indexOf(t); i >= 0; i = lower.indexOf(t, i + 1)) {
        for (var j = i; j < i + t.length && j < marks.length; j++) {
          marks[j] = true;
        }
      }
    }
    if (!marks.contains(true)) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
    }
    final spans = <TextSpan>[];
    var start = 0;
    for (var i = 1; i <= text.length; i++) {
      if (i == text.length || marks[i] != marks[start]) {
        spans.add(
          TextSpan(
            text: text.substring(start, i),
            style: marks[start]
                ? TextStyle(
                    backgroundColor: highlight,
                    fontWeight: FontWeight.w800,
                  )
                : null,
          ),
        );
        start = i;
      }
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
