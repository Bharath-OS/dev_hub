import 'package:dev_hub/features/subscription/domain/phone_country_codes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('composes an India mobile number into E.164', () {
    expect(
      PhoneCountryCodes.compose(
        country: PhoneCountryCodes.india,
        nationalNumber: '98765 43210',
      ),
      '+919876543210',
    );
  });

  test('rejects a national number with the wrong length', () {
    expect(
      PhoneCountryCodes.compose(
        country: PhoneCountryCodes.india,
        nationalNumber: '98765',
      ),
      isNull,
    );
  });

  test('composes a United States number with the +1 code', () {
    final unitedStates = PhoneCountryCodes.all.firstWhere(
      (country) => country.name == 'United States',
    );
    expect(
      PhoneCountryCodes.compose(
        country: unitedStates,
        nationalNumber: '2025550147',
      ),
      '+12025550147',
    );
  });
}
