import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Big pill button with a round arrow badge on the right. Shrinks a little
/// while pressed and shows a spinner in the badge while [loading].
class PillActionButton extends StatefulWidget {
  const PillActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData icon;

  @override
  State<PillActionButton> createState() => _PillActionButtonState();
}

class _PillActionButtonState extends State<PillActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final enabled = widget.onPressed != null && !widget.loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 64,
            padding: const EdgeInsets.fromLTRB(28, 8, 8, 8),
            decoration: ShapeDecoration(
              color: p.accent,
              shape: const StadiumBorder(),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      widget.label,
                      key: ValueKey(widget.label),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: p.onAccent,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.onAccent,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: widget.loading
                        ? Padding(
                            key: const ValueKey('loading'),
                            padding: const EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: p.accent,
                            ),
                          )
                        : Icon(
                            widget.icon,
                            key: const ValueKey('icon'),
                            color: p.accent,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
