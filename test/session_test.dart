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
        'plan': 'standard',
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
  
    test('keeps the sender ID receipt and the bank details', () {
      final session = SessionModel.fromJson({
        'stage': 'ready',
        'user': {'id': 1, 'mobile': '94771234567'},
        'tenant': {
          'id': 1,
          'sms_sender': {
            'name': 'SamanMaths',
            'status': 'payment',
            'note': 'The amount cannot be read.',
            'receipt': {'status': 'rejected', 'amount': 4800, 'uploaded_at': '2026-12-14T10:00:00+05:30'},
          },
        },
        'sms_pricing': {
          'sender_id_fee': 4800,
          'sms_rate_english': 0.7,
          'sms_rate_sinhala': null,
          'bank': {'bank_name': 'Commercial Bank', 'account_number': '8001234567'},
        },
      });

      expect(session.tenant.smsSenderNote, 'The amount cannot be read.');
      expect(session.tenant.smsReceipt?.status, 'rejected');
      expect(session.tenant.smsReceipt?.amount, 4800);
      expect(session.smsPricing.bank.isSet, isTrue);
      expect(session.smsPricing.sinhalaOrEnglish, 0.7);
      expect(SessionModel.fromJson(session.toJson()), session);
    });

    test('counts SMS parts and cost', () {
      const pricing = SmsPricing(englishRate: 0.70, sinhalaRate: 0.70);

      expect(pricing.costOf('a' * 160).parts, 1);
      expect(pricing.costOf('a' * 161).parts, 2);
      expect(pricing.costOf('ස' * 70).parts, 1);
      expect(pricing.costOf('ස' * 71).parts, 2);
      expect(pricing.costOf('ස' * 71).unicode, isTrue);
      expect(pricing.costOf('a' * 161).cost, closeTo(1.40, 0.001));
      expect(pricing.costOf('').parts, 0);
    });
  
    test('keeps the ID card stock', () {
      final session = SessionModel.fromJson({
        'stage': 'ready',
        'user': {'id': 1, 'mobile': '94771234567'},
        'tenant': {
          'id': 1,
          'card_stock': {'issued': 25, 'given': 12, 'free': 12, 'replaced': 1, 'low': true, 'low_limit': 15, 'contact': '0768971213'},
        },
      });

      expect(session.tenant.cardStock.issued, 25);
      expect(session.tenant.cardStock.free, 12);
      expect(session.tenant.cardStock.replaced, 1);
      expect(session.tenant.cardStock.low, isTrue);
      expect(session.tenant.cardStock.contact, '0768971213');
      expect(SessionModel.fromJson(session.toJson()), session);
    });
  
    test('keeps the receipt settings', () {
      final session = SessionModel.fromJson({
        'stage': 'ready',
        'user': {'id': 1, 'mobile': '94771234567'},
        'tenant': {
          'id': 1,
          'settings': {'print_receipts': true, 'sms_receipts': false},
          'sms_sender': {'name': 'SamanMaths', 'status': 'approved'},
        },
      });

      expect(session.tenant.printReceipts, isTrue);
      expect(session.tenant.smsReceipts, isFalse);
      expect(session.tenant.hasSenderId, isTrue);
      expect(SessionModel.fromJson(session.toJson()), session);
    });
  });
}
