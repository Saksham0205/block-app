import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../state/strict_mode.dart';
import '../theme/tokens.dart';
import 'neo.dart';

/// Requests the Strict Mode PIN only when Strict Mode is active.
Future<bool> passStrictGate(
  BuildContext context,
  WidgetRef ref, {
  required String action,
}) async {
  final strict = ref.read(strictModeProvider).value;
  if (strict == null || !strict.enabled) return true;
  final controller = TextEditingController();
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Row(
        children: [
          const Icon(LucideIcons.lockKeyhole, color: AppColors.coral),
          const SizedBox(width: 10),
          Text('Strict Mode', style: AppText.heading),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Enter your PIN to $action.', style: AppText.bodyMuted),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'PIN',
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        NeoButton(
          label: 'Unlock',
          compact: true,
          expand: false,
          onPressed: () async {
            final valid = await ref
                .read(strictModeProvider.notifier)
                .verify(controller.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, valid);
          },
        ),
      ],
    ),
  );
  controller.dispose();
  if (accepted != true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Strict Mode PIN required.')));
  }
  return accepted ?? false;
}
