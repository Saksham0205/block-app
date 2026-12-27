import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/block_rule.dart';
import '../models/installed_app.dart';
import '../services/native_bridge.dart';

const _rulesKey = 'block_rules_v1';
const _pauseUntilKey = 'block_pause_until_v1';
const _focusSessionKey = 'block_focus_session_v1';

/// A device-wide, time-limited pause. Rules remain saved and are restored
/// automatically by the native blockers when this instant passes.
class FocusPause {
  const FocusPause(this.until);

  final DateTime until;

  bool isActiveAt(DateTime now) => now.isBefore(until);
}

/// The list of block rules. Persisted locally and mirrored to the native
/// blocking service on every change.
class RulesNotifier extends AsyncNotifier<List<BlockRule>> {
  @override
  Future<List<BlockRule>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_rulesKey);
    final rules = raw == null
        ? <BlockRule>[]
        : (jsonDecode(raw) as List)
              .map((e) => BlockRule.fromJson(e as Map<String, dynamic>))
              .toList();
    // Make sure the service has what we have, e.g. after an app update.
    unawaited(NativeBridge.instance.syncRules(rules));
    return rules;
  }

  Future<void> upsert(BlockRule rule) async {
    final current = [...?state.value];
    final index = current.indexWhere((r) => r.id == rule.id);
    if (index == -1) {
      current.insert(0, rule);
    } else {
      current[index] = rule;
    }
    await _save(current);
  }

  Future<void> toggle(String id, bool enabled) async {
    await _save([
      for (final r in [...?state.value])
        if (r.id == id) r.copyWith(enabled: enabled) else r,
    ]);
  }

  Future<void> remove(String id) async {
    await _save([...?state.value]..removeWhere((r) => r.id == id));
  }

  Future<void> _save(List<BlockRule> rules) async {
    state = AsyncData(rules);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _rulesKey,
      jsonEncode(rules.map((r) => r.toJson()).toList()),
    );
    await NativeBridge.instance.syncRules(rules);
  }
}

final rulesProvider = AsyncNotifierProvider<RulesNotifier, List<BlockRule>>(
  RulesNotifier.new,
);

class PauseNotifier extends AsyncNotifier<FocusPause?> {
  @override
  Future<FocusPause?> build() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _pauseUntilKey,
    );
    final until = raw == null ? null : DateTime.tryParse(raw);
    if (until == null || !until.isAfter(DateTime.now())) {
      if (raw != null) {
        await (await SharedPreferences.getInstance()).remove(_pauseUntilKey);
        unawaited(NativeBridge.instance.setPauseUntil(null));
      }
      return null;
    }
    unawaited(NativeBridge.instance.setPauseUntil(until));
    return FocusPause(until);
  }

  Future<void> pauseFor(Duration duration) =>
      pauseUntil(DateTime.now().add(duration));

  Future<void> pauseUntil(DateTime until) async {
    state = AsyncData(FocusPause(until));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pauseUntilKey, until.toIso8601String());
    await NativeBridge.instance.setPauseUntil(until);
  }

  Future<void> clear() async {
    state = const AsyncData(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pauseUntilKey);
    await NativeBridge.instance.setPauseUntil(null);
  }
}

final pauseProvider = AsyncNotifierProvider<PauseNotifier, FocusPause?>(
  PauseNotifier.new,
);

/// A one-off session that temporarily activates one existing block rule.
class FocusSession {
  const FocusSession({required this.ruleId, required this.until});

  final String ruleId;
  final DateTime until;

  bool isActiveAt(DateTime now) => now.isBefore(until);

  Map<String, dynamic> toJson() => {
    'ruleId': ruleId,
    'until': until.toIso8601String(),
  };

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
    ruleId: json['ruleId'] as String,
    until: DateTime.parse(json['until'] as String),
  );
}

class FocusSessionNotifier extends AsyncNotifier<FocusSession?> {
  @override
  Future<FocusSession?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_focusSessionKey);
    FocusSession? session;
    try {
      if (raw != null) {
        session = FocusSession.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    if (session == null || !session.isActiveAt(DateTime.now())) {
      if (raw != null) {
        await prefs.remove(_focusSessionKey);
        unawaited(NativeBridge.instance.setFocusSession(null, null));
      }
      return null;
    }
    unawaited(
      NativeBridge.instance.setFocusSession(session.ruleId, session.until),
    );
    return session;
  }

  Future<void> start(String ruleId, Duration duration) async {
    final session = FocusSession(
      ruleId: ruleId,
      until: DateTime.now().add(duration),
    );
    state = AsyncData(session);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_focusSessionKey, jsonEncode(session.toJson()));
    await NativeBridge.instance.setFocusSession(session.ruleId, session.until);
  }

  Future<void> stop() async {
    state = const AsyncData(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_focusSessionKey);
    await NativeBridge.instance.setFocusSession(null, null);
  }
}

final focusSessionProvider =
    AsyncNotifierProvider<FocusSessionNotifier, FocusSession?>(
      FocusSessionNotifier.new,
    );

final installedAppsProvider = FutureProvider<List<InstalledApp>>(
  (ref) => NativeBridge.instance.getInstalledApps(),
);

/// Whether the accessibility service that does the actual blocking is on.
/// Call `ref.invalidate` when the app resumes to re-check.
final serviceEnabledProvider = FutureProvider<bool>(
  (ref) => NativeBridge.instance.isBlockingServiceEnabled(),
);
