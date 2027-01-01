class PhoneCountryCode {
  final String name;
  final String dialCode;
  final int nationalDigits;

  const PhoneCountryCode({
    required this.name,
    required this.dialCode,
    required this.nationalDigits,
  });

  String get label => '$name  $dialCode';

  @override
  bool operator ==(Object other) {
    return other is PhoneCountryCode &&
        other.name == name &&
        other.dialCode == dialCode &&
        other.nationalDigits == nationalDigits;
  }

  @override
  int get hashCode => Object.hash(name, dialCode, nationalDigits);
}

abstract final class PhoneCountryCodes {
  static const PhoneCountryCode india = PhoneCountryCode(
    name: 'India',
    dialCode: '+91',
    nationalDigits: 10,
  );

  static const List<PhoneCountryCode> all = [
    india,
    PhoneCountryCode(name: 'United States', dialCode: '+1', nationalDigits: 10),
    PhoneCountryCode(
      name: 'United Kingdom',
      dialCode: '+44',
      nationalDigits: 10,
    ),
    PhoneCountryCode(
      name: 'United Arab Emirates',
      dialCode: '+971',
      nationalDigits: 9,
    ),
    PhoneCountryCode(name: 'Singapore', dialCode: '+65', nationalDigits: 8),
    PhoneCountryCode(name: 'Australia', dialCode: '+61', nationalDigits: 9),
    PhoneCountryCode(name: 'Canada', dialCode: '+1', nationalDigits: 10),
    PhoneCountryCode(name: 'Germany', dialCode: '+49', nationalDigits: 11),
  ];

  /// Builds an E.164 contact from a country code and the national number.
  static String? compose({
    required PhoneCountryCode country,
    required String nationalNumber,
  }) {
    final digits = nationalNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length != country.nationalDigits) return null;
    final contact = '${country.dialCode}$digits';
    if (!RegExp(r'^\+\d{10,15}$').hasMatch(contact)) return null;
    return contact;
  }
}
