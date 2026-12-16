import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';

/// /api/v1/admissions, /api/v1/receipts (server: AdmissionController, ReceiptController).
class PaymentRemoteDataSource {
  const PaymentRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<Admission>> admissions() async => _list(await _api.get('/admissions'));

  Future<Admission> saveAdmission(Admission a) async {
    final json = a.id == null
        ? await _api.post('/admissions', AdmissionModel.toRequestJson(a))
        : await _api.put('/admissions/${a.id}', AdmissionModel.toRequestJson(a));
    return AdmissionModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Students who still owe admissions
  Future<List<UnpaidAdmissions>> unpaid({String search = ''}) async {
    final query = search.trim().isEmpty ? '' : '?search=${Uri.encodeQueryComponent(search.trim())}';
    final json = await _api.get('/admissions/unpaid$query');
    return [
      for (final row in (json['data'] as List? ?? const []))
        if (row is Map<String, dynamic>)
          UnpaidAdmissions(
            studentJson: row['student'] as Map<String, dynamic>,
            admissions: _list({'data': row['admissions']}),
            total: (row['total'] as num?)?.toDouble() ?? 0,
          ),
    ];
  }

  Future<List<Admission>> studentAdmissions(int studentId) async =>
      _list(await _api.get('/students/$studentId/admissions'));

  Future<Receipt> payAdmissions(Receipt draft) async {
    final json = await _api.post('/receipts/admissions', ReceiptModel.toRequestJson(draft));
    return ReceiptModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  static List<Admission> _list(Map<String, dynamic> json) => [
        for (final item in (json['data'] as List? ?? const []))
          if (item is Map<String, dynamic>) AdmissionModel.fromJson(item),
      ];
}
