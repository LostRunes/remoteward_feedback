import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Scrollable step content with the main action pinned to the bottom.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    super.key,
    required this.child,
    required this.action,
    this.footnote,
  });

  final Widget child;
  final Widget action;
  final Widget? footnote;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: child,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              action
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 250.ms)
                  .slideY(begin: 0.4, curve: Curves.easeOutCubic),
              if (footnote != null) ...[const SizedBox(height: 10), footnote!],
            ],
          ),
        ),
      ],
    );
  }
}
