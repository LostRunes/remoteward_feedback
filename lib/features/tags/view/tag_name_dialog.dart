import 'package:flutter/material.dart';

import '../../../data/repositories/tag_repository.dart';

/// Asks for a tag name. Returns null when cancelled.
Future<String?> showTagNameDialog(
  BuildContext context, {
  String title = 'New tag',
  String initial = '',
  String action = 'Add',
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _TagNameDialog(title: title, initial: initial, action: action),
);

class _TagNameDialog extends StatefulWidget {
  const _TagNameDialog({
    required this.title,
    required this.initial,
    required this.action,
  });

  final String title;
  final String initial;
  final String action;

  @override
  State<_TagNameDialog> createState() => _TagNameDialogState();
}

class _TagNameDialogState extends State<_TagNameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) return;
    Navigator.pop(context, _name.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: TagRepository.maxLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(
        hintText: 'e.g. Login, Payments, Crash on start',
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
        onPressed: _submit,
        child: Text(widget.action),
      ),
    ],
  );
}
