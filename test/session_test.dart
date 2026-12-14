import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';
import 'package:nexora_tutor/features/auth/domain/entities/session.dart';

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

  test('older answers without a stage still work', () {
    final old = SessionModel.fromJson({'needs_onboarding': true, 'user': {'id': 1}, 'tenant': {'id': 2}});
    expect(old.stage, TutorStage.profile);
  });

  group('SessionModel', () {
    final json = {
      'stage': 'pending',
      'stage_message': 'Waiting for Nexora',
      'user': {'id': 1, 'name': 'Saman', 'mobile': '94771234567', 'role': 'owner'},
      'sms_pricing': {'sender_id_fee': 5000, 'sms_rate_english': 0.7, 'sms_rate_sinhala': null},
      'tenant': {
        'subjects': ['Maths', 'Science'],
        'grades': ['10', '11'],
        'status': 'pending',
        'sms_sender': {'name': 'SamanMaths', 'status': 'requested'},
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

      expect(session.stage, TutorStage.pending);
      expect(session.needsOnboarding, isFalse);
      expect(session.tenant.subjects, ['Maths', 'Science']);
      expect(session.tenant.smsSenderStatus, 'requested');
      expect(session.smsPricing.senderIdFee, 5000);
      expect(session.smsPricing.sinhalaRate, isNull);
      expect(session.user.name, 'Saman');
      expect(session.user.isOwner, isTrue);
      expect(session.tenant.id, 7);
      expect(session.tenant.trialEndsAt, DateTime(2027, 1, 9));
    });

    test('survives a save and load (offline copy)', () {
      final session = SessionModel.fromJson(json);

      expect(SessionModel.fromJson(session.toJson()), session);
    });
  
    test('keeps the messages from Nexora', () {
      final session = SessionModel.fromJson({
        'stage': 'ready',
        'user': {'id': 1, 'mobile': '94771234567'},
        'tenant': {'id': 1},
        'notices': [
          {'id': 7, 'level': 'warning', 'message': 'Please pay the fee.', 'created_at': '2026-12-14T10:00:00+05:30'},
        ],
      });

      expect(session.notices.single.message, 'Please pay the fee.');
      expect(session.notices.single.isWarning, isTrue);
      expect(SessionModel.fromJson(session.toJson()).notices, session.notices);
    });
  });
}
