import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/bloc/auth_bloc.dart';

/// Placeholder until the feedback flow is built: shows the owner session.
class UserDetailsPage extends StatelessWidget {
  const UserDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    final owner = state is Authenticated ? state.owner : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('User details'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () =>
                context.read<AuthBloc>().add(const SignOutRequested()),
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Signed in as ${owner?.displayName ?? ''}\n${owner?.email ?? ''}',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
