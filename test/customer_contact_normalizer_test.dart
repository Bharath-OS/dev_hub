import 'package:dev_hub/features/subscription/domain/customer_contact_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CustomerContactNormalizer', () {
    test('adds +91 when ten-digit Indian number is entered', () {
      expect(
        CustomerContactNormalizer.normalize('9876543210'),
        '+919876543210',
      );
    });

    test('keeps fully qualified international numbers', () {
      expect(
        CustomerContactNormalizer.normalize('+14155552671'),
        '+14155552671',
      );
    });

    test('returns null for too-short input', () {
      expect(CustomerContactNormalizer.normalize('12345'), isNull);
      expect(CustomerContactNormalizer.normalize(''), isNull);
    });

    test('isValid accepts normalized Indian mobile', () {
      expect(CustomerContactNormalizer.isValid('+919876543210'), isTrue);
    });
  });
}