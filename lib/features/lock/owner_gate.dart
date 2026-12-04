import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../entries/view/widgets/locked_view.dart';
import 'owner_lock_cubit.dart';

/// Shows [child] only while the owner lock is open; otherwise the locked
/// screen with an unlock button.
class OwnerGate extends StatelessWidget {
  const OwnerGate({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OwnerLockCubit, OwnerLockState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, s) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.message!))),
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, s) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.97, end: 1.0).animate(a),
            child: c,
          ),
        ),
        child: s.unlocked
            ? KeyedSubtree(key: const ValueKey('open'), child: child)
            : LockedView(
                key: const ValueKey('locked'),
                title: title,
                description: description,
                unlocking: s.status == LockStatus.unlocking,
                onUnlock: () => context.read<OwnerLockCubit>().unlock(),
              ),
      ),
    );
  }
}
