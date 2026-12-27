import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _enabledKey = 'strict_mode_enabled_v1';
const _saltKey = 'strict_mode_salt_v1';
const _digestKey = 'strict_mode_digest_v1';

/// Local protection for changes to blocks. This deliberately protects the
/// Block interface only; platform-level uninstall protection is separate.
class StrictModeState {
  const StrictModeState({required this.enabled, required this.configured});

  final bool enabled;
  final bool configured;
}

String pinDigest(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

class StrictModeNotifier extends AsyncNotifier<StrictModeState> {
  @override
  Future<StrictModeState> build() async {
    final prefs = await SharedPreferences.getInstance();
    final configured =
        prefs.containsKey(_saltKey) && prefs.containsKey(_digestKey);
    return StrictModeState(
      enabled: configured && (prefs.getBool(_enabledKey) ?? false),
      configured: configured,
    );
  }

  Future<void> enable(String pin) async {
    if (!isValidPin(pin)) throw ArgumentError.value(pin, 'pin');
    final random = Random.secure();
    final salt = base64UrlEncode(
      List<int>.generate(18, (_) => random.nextInt(256)),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_saltKey, salt);
    await prefs.setString(_digestKey, pinDigest(pin, salt));
    await prefs.setBool(_enabledKey, true);
    state = const AsyncData(StrictModeState(enabled: true, configured: true));
  }

  Future<bool> verify(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_saltKey);
    final digest = prefs.getString(_digestKey);
    return salt != null && digest != null && pinDigest(pin, salt) == digest;
  }

  Future<bool> disable(String pin) async {
    if (!await verify(pin)) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
    state = const AsyncData(StrictModeState(enabled: false, configured: true));
    return true;
  }
}

bool isValidPin(String pin) => RegExp(r'^\d{4,8}$').hasMatch(pin);

final strictModeProvider =
    AsyncNotifierProvider<StrictModeNotifier, StrictModeState>(
      StrictModeNotifier.new,
    );
