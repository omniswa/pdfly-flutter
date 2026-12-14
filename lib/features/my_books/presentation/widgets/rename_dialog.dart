import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';

/// Pops with the new title, or `null` when cancelled.
class RenameDialog extends StatefulWidget {
  const RenameDialog({super.key, required this.initialTitle});

  final String initialTitle;

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> {
  late final TextEditingController _title = TextEditingController(
    text: widget.initialTitle,
  )..selection = TextSelection(
    baseOffset: 0,
    extentOffset: widget.initialTitle.length,
  );

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isNotEmpty) Navigator.pop(context, title);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(AppStrings.rename),
    content: TextField(
      controller: _title,
      autofocus: true,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(AppStrings.cancel),
      ),
      FilledButton(onPressed: _submit, child: const Text(AppStrings.save)),
    ],
  );
}
