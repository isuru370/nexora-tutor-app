import 'package:nexora_tutor/core/storage/app_preferences.dart';
import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';

/// On the phone:
///  - admissions_cache   last admission list (for the popup offline)
///  - receipts_pending   receipts made offline, waiting to be sent
///  - OFF numbers        this phone's code + a running number (OFF-A7K2-0001)
class PaymentLocalDataSource {
  const PaymentLocalDataSource(this._cache, this._prefs);

  static const _admissionsKey = 'admissions_cache';
  static const _pendingKey = 'receipts_pending';

  final LocalCache _cache;
  final AppPreferences _prefs;

  Future<List<Admission>> getAdmissions() async =>
      (await _cache.readList(_admissionsKey)).map(AdmissionModel.fromJson).toList();

  Future<void> saveAdmissions(List<Admission> list) =>
      _cache.writeList(_admissionsKey, list.map(AdmissionModel.toJson).toList());

  Future<List<Receipt>> getPending() async =>
      (await _cache.readList(_pendingKey)).map((j) => ReceiptModel.fromJson(j, isSynced: false)).toList();

  Future<void> addPending(Receipt receipt) async {
    final pending = await getPending();
    pending.removeWhere((r) => r.clientUuid == receipt.clientUuid);
    await _savePending([...pending, receipt]);
  }

  Future<void> removePending(String clientUuid) async {
    final pending = await getPending();
    await _savePending(pending.where((r) => r.clientUuid != clientUuid).toList());
  }

  /// OFF-A7K2-0001, OFF-A7K2-0002 ... (never the same on this phone)
  Future<String> nextOfflineNo() async {
    final code = await _prefs.deviceCode();
    final n = await _prefs.nextOfflineReceiptNumber();
    return 'OFF-$code-${n.toString().padLeft(4, '0')}';
  }

  Future<void> _savePending(List<Receipt> pending) =>
      _cache.writeList(_pendingKey, pending.map(ReceiptModel.toJson).toList());
}
