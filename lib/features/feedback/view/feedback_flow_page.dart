import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/widgets/app_logo.dart';
import '../../../app/widgets/owner_avatar.dart';
import '../../../app/widgets/step_header.dart';
import '../../../core/di/injection.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../export/view/owner_sheet.dart';
import '../bloc/feedback_flow_bloc.dart';
import 'steps/bug_description_step.dart';
import 'steps/media_step.dart';
import 'steps/thank_you_step.dart';
import 'steps/user_details_step.dart';

/// Hosts the four feedback screens and animates between them with a
/// shared-axis transition (backwards when the user goes back).
class FeedbackFlowPage extends StatelessWidget {
  const FeedbackFlowPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<FeedbackFlowBloc>(),
    child: const _FeedbackFlowView(),
  );
}

class _FeedbackFlowView extends StatelessWidget {
  const _FeedbackFlowView();

  static const _headers = {
    FlowStep.userDetails: (
      'Who’s reporting?',
      'So the team can follow up if needed.',
    ),
    FlowStep.bugDescription: (
      'What went wrong?',
      'Pick a category and describe the issue.',
    ),
    FlowStep.media: ('Show us', 'Add screenshots, photos or a short video.'),
  };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final owner = auth is Authenticated ? auth.owner : null;

    return BlocConsumer<FeedbackFlowBloc, FeedbackFlowState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!))),
      buildWhen: (a, b) => a.step != b.step,
      builder: (context, state) {
        final step = state.step;
        final canGoBack =
            step == FlowStep.bugDescription || step == FlowStep.media;
        final header = _headers[step];

        return PopScope(
          canPop: !canGoBack,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              context.read<FeedbackFlowBloc>().add(const StepBackRequested());
            }
          },
          child: Scaffold(
            appBar: AppBar(
              leading: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: canGoBack
                    ? IconButton(
                        key: const ValueKey('back'),
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => context.read<FeedbackFlowBloc>().add(
                          const StepBackRequested(),
                        ),
                      )
                    : const Padding(
                        key: ValueKey('logo'),
                        padding: EdgeInsets.all(10),
                        child: AppLogo(size: 36),
                      ),
              ),
              title: const Text('RemoteWard'),
              actions: [
                if (owner != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Tooltip(
                      message: 'Owner menu',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => showOwnerSheet(context, owner),
                        child: OwnerAvatar(owner: owner, radius: 19),
                      ),
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: Column(
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: header == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                            child: StepHeader(
                              index: step.index,
                              total: 3,
                              title: header.$1,
                              subtitle: header.$2,
                            ),
                          ),
                  ),
                  Expanded(
                    child: PageTransitionSwitcher(
                      duration: const Duration(milliseconds: 420),
                      reverse: !state.forward,
                      transitionBuilder: (child, primary, secondary) =>
                          SharedAxisTransition(
                            animation: primary,
                            secondaryAnimation: secondary,
                            transitionType: SharedAxisTransitionType.horizontal,
                            fillColor: AppPalette.of(context).canvas,
                            child: child,
                          ),
                      child: KeyedSubtree(
                        key: ValueKey(step),
                        child: switch (step) {
                          FlowStep.userDetails => const UserDetailsStep(),
                          FlowStep.bugDescription => const BugDescriptionStep(),
                          FlowStep.media => const MediaStep(),
                          FlowStep.thankYou => const ThankYouStep(),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
