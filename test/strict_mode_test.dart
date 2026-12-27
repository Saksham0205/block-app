import 'package:block/state/strict_mode.dart';
import 'package:block/state/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Strict Mode PIN rules', () {
    test('accepts only 4 to 8 digits', () {
      expect(isValidPin('1234'), isTrue);
      expect(isValidPin('12345678'), isTrue);
      expect(isValidPin('123'), isFalse);
      expect(isValidPin('123456789'), isFalse);
      expect(isValidPin('12ab'), isFalse);
    });

    test('digest is deterministic but salt-specific', () {
      expect(pinDigest('1234', 'salt-a'), pinDigest('1234', 'salt-a'));
      expect(pinDigest('1234', 'salt-a'), isNot(pinDigest('1234', 'salt-b')));
      expect(pinDigest('1234', 'salt-a'), isNot(pinDigest('4321', 'salt-a')));
    });
  });

  group('Focus sessions', () {
    test('round-trips and expires at its end', () {
      final session = FocusSession(
        ruleId: 'study',
        until: DateTime(2026, 12, 27, 10),
      );
      final restored = FocusSession.fromJson(session.toJson());
      expect(restored.ruleId, 'study');
      expect(restored.isActiveAt(DateTime(2026, 12, 27, 9, 59)), isTrue);
      expect(restored.isActiveAt(DateTime(2026, 12, 27, 10)), isFalse);
    });
  });
}
