import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/validators.dart';
import '../../../data/models/device_owner.dart';
import '../../auth/bloc/auth_bloc.dart';

/// Lets the owner change the name shown in the app and in CSV exports.
/// The Google account name itself is not changed.
Future<void> editOwnerName(BuildContext context, DeviceOwner owner) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _EditNameDialog(owner: owner),
  );
  if (name != null && context.mounted) {
    context.read<AuthBloc>().add(OwnerRenamed(name));
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.owner});

  final DeviceOwner owner;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _name = TextEditingController(text: widget.owner.name ?? '');
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) Navigator.pop(context, _name.text);
  }

  @override
  Widget build(BuildContext context) {
    final google = widget.owner.displayName;
    final custom = widget.owner.nickname != null;
    return AlertDialog(
      title: const Text('Your name'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: Validators.nameMax,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Name'),
              validator: Validators.name,
              onFieldSubmitted: (_) => _save(),
            ),
            const Text(
              'Shown in the app and in the Device Owner column of exports. '
              'Your Google account isn’t changed.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        if (custom && google != null)
          TextButton(
            // An empty nickname falls back to the Google name.
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('Use Google name'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
