import 'package:dev_hub/core/utils/firestore_time.dart';

class BillingInvoice {
  final String id;
  final String status;
  final int amountPaise;
  final String currency;
  final DateTime? paidAt;
  final DateTime? issuedAt;
  final String? shortUrl;

  const BillingInvoice({
    required this.id,
    required this.status,
    required this.amountPaise,
    required this.currency,
    this.paidAt,
    this.issuedAt,
    this.shortUrl,
  });

  DateTime? get displayAt => paidAt ?? issuedAt;

  factory BillingInvoice.fromMap(Map<String, dynamic> map) {
    return BillingInvoice(
      id: (map['id'] as String?)?.trim() ?? '',
      status: (map['status'] as String?)?.trim() ?? '',
      amountPaise: (map['amount'] as num?)?.toInt() ?? 0,
      currency: (map['currency'] as String?)?.trim().isNotEmpty == true
          ? (map['currency'] as String).trim()
          : 'INR',
      paidAt: readFirestoreDateTime(map['paidAt']),
      issuedAt: readFirestoreDateTime(map['issuedAt']),
      shortUrl: (map['shortUrl'] as String?)?.trim(),
    );
  }
}
