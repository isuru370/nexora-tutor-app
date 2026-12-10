import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

void main() {
  group('Phone', () {
    test('normalizes Sri Lankan mobile numbers', () {
      expect(Phone.normalize('0771234567'), '94771234567');
      expect(Phone.normalize('771234567'), '94771234567');
      expect(Phone.normalize('+94 77 123 4567'), '94771234567');
      expect(Phone.normalize('94771234567'), '94771234567');
      expect(Phone.normalize('0112345678'), isNull);
      expect(Phone.normalize('123'), isNull);
    });

    test('displays a local number', () {
      expect(Phone.display('94771234567'), '077 123 4567');
    });
  });

  group('SessionModel', () {
    final json = {
      'needs_onboarding': false,
      'user': {'id': 1, 'name': 'Saman', 'mobile': '94771234567', 'role': 'owner'},
      'tenant': {
        'id': 7,
        'name': 'Saman Sir Maths',
        'subject': 'Maths',
        'plan': 'trial',
        'trial_ends_at': '2027-01-09',
        'sms_balance': 0,
      },
    };

    test('reads the server JSON', () {
      final session = SessionModel.fromJson(json);

      expect(session.needsOnboarding, isFalse);
      expect(session.user.name, 'Saman');
      expect(session.user.isOwner, isTrue);
      expect(session.tenant.id, 7);
      expect(session.tenant.trialEndsAt, DateTime(2027, 1, 9));
    });

    test('survives a save and load (offline copy)', () {
      final session = SessionModel.fromJson(json);

      expect(SessionModel.fromJson(session.toJson()), session);
    });
  });
}
