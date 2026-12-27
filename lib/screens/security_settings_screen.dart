import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../state/strict_mode.dart';
import '../theme/tokens.dart';
import '../widgets/neo.dart';

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState
    extends ConsumerState<SecuritySettingsScreen> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _enable() async {
    if (!isValidPin(_pin.text)) {
      setState(() => _error = 'Use a 4 to 8 digit PIN.');
      return;
    }
    if (_pin.text != _confirm.text) {
      setState(() => _error = 'Those PINs do not match.');
      return;
    }
    await ref.read(strictModeProvider.notifier).enable(_pin.text);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _disable() async {
    final valid = await ref
        .read(strictModeProvider.notifier)
        .disable(_pin.text);
    if (!valid) {
      setState(() => _error = 'That PIN is not correct.');
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(strictModeProvider).value;
    final enabled = state?.enabled ?? false;
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + inset.bottom),
              children: [
                Row(
                  children: [
                    NeoIconButton(
                      icon: LucideIcons.arrowLeft,
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Strict Mode', style: AppText.title),
                const SizedBox(height: 10),
                Text(
                  enabled ? 'Protection changes require your PIN.' : 'Put a deliberate speed bump in front of changing your blocks.',
                  style: AppText.bodyMuted,
                ),
                const SizedBox(height: 28),
                NeoSurface(
                  color: enabled ? const Color(0xFF1E1114) : AppColors.surface,
                  borderColor: enabled
                      ? AppColors.coral.withValues(alpha: 0.55)
                      : AppColors.line,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            enabled
                                ? LucideIcons.lockKeyhole
                                : LucideIcons.shieldCheck,
                            color: enabled ? AppColors.coral : AppColors.violet,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            enabled
                                ? 'Strict Mode is on'
                                : 'Protect your rules',
                            style: AppText.subheading,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'A PIN is required to create, edit, duplicate, disable, delete, or pause a block.',
                        style: AppText.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  enabled ? 'Enter PIN to turn it off' : 'Choose a PIN',
                  style: AppText.heading,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'PIN',
                    counterText: '',
                  ),
                ),
                if (!enabled) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Confirm PIN',
                      counterText: '',
                    ),
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _error!,
                      style: AppText.caption.copyWith(color: AppColors.coral),
                    ),
                  ),
                const SizedBox(height: 22),
                NeoButton(
                  label: enabled
                      ? 'Turn off Strict Mode'
                      : 'Turn on Strict Mode',
                  icon: enabled
                      ? LucideIcons.lockOpen
                      : LucideIcons.lockKeyhole,
                  color: enabled ? AppColors.coral : AppColors.violet,
                  onPressed: enabled ? _disable : _enable,
                ),
                const SizedBox(height: 18),
                Text(
                  'This protects Block’s controls on this device. It does not prevent uninstalling the app or clearing device data.',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
