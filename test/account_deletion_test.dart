import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/features/auth/data/models/session_model.dart';

void main() {
  test('the delete request date comes from the server and is kept on the phone', () {
    final json = {
      'stage': 'ready',
      'user': {'id': 1, 'name': 'Saman', 'mobile': '94771234567', 'role': 'owner'},
      'tenant': {'id': 7, 'name': 'Saman Sir Maths', 'plan': 'standard', 'sms_balance': 0, 'deletion_requested_at': '2026-12-15T09:00:00+00:00'},
    };
    final session = SessionModel.fromJson(json);
    expect(session.tenant.deletionRequestedAt, DateTime.utc(2026, 12, 15, 9).toLocal());

    final again = SessionModel.fromJson(session.toJson());
    expect(again.tenant.deletionRequestedAt, session.tenant.deletionRequestedAt);

    json['tenant'] = {'id': 7, 'plan': 'standard', 'sms_balance': 0, 'deletion_requested_at': null};
    expect(SessionModel.fromJson(json).tenant.deletionRequestedAt, isNull);
  });
}
