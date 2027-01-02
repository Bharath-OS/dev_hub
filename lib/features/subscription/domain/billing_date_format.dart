import 'package:intl/intl.dart';

/// Formats Razorpay and Cloud Function timestamps on the India billing calendar.
///
/// The device timezone is not used, so a wrong phone clock cannot change the
/// date shown for renewal, cancel, or an invoice.
abstract final class BillingDateFormat {
  static final DateFormat _day = DateFormat('d MMM y');

  static DateTime indiaCalendar(DateTime value) {
    return value.toUtc().add(const Duration(hours: 5, minutes: 30));
  }

  static String day(DateTime value) => _day.format(indiaCalendar(value));
}
