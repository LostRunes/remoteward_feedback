import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';

/// Colours a tag can have. Stored as an index so they look the same in every
/// theme.
const tagColors = [
  Color(0xFFC6F432), // lime
  Color(0xFF3FC1C0), // teal
  Color(0xFFF29CA3), // pink
  Color(0xFFFFC36B), // peach
  Color(0xFF9B8CFF), // lavender
  Color(0xFF6FB7FF), // sky
  Color(0xFFFF7A59), // coral
  Color(0xFFB8C4C9), // stone
];

/// Colour for a tag that was deleted but is still on old entries.
const deletedTagColor = Color(0xFFB8C4C9);

/// The tags a fresh install starts with (the old fixed categories).
const defaultTags = [
  'Crash',
  'UI glitch',
  'Slow / laggy',
  'Wrong data',
  'Feature request',
  'Other',
];

/// A label the owner can put on feedback, managed in Settings.
class Tag extends Equatable {
  const Tag({
    required this.id,
    required this.name,
    required this.colorIndex,
    required this.sortOrder,
    this.usage = 0,
  });

  final int id;
  final String name;
  final int colorIndex;
  final int sortOrder;

  /// How many entries carry this tag.
  final int usage;

  Color get color => tagColors[colorIndex % tagColors.length];

  @override
  List<Object?> get props => [id, name, colorIndex, sortOrder, usage];
}
