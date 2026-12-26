import 'package:dev_hub/features/profile/domain/display_name_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DisplayNameValidator.validate', () {
    const current = 'Ada Lovelace';

    test('rejects empty names', () {
      expect(DisplayNameValidator.validate('', current), isNotNull);
      expect(DisplayNameValidator.validate('   ', current), isNotNull);
    });

    test('rejects unchanged names', () {
      expect(DisplayNameValidator.validate('Ada Lovelace', current), isNotNull);
    });

    test('accepts a different non-empty name', () {
      expect(DisplayNameValidator.validate('Grace Hopper', current), isNull);
    });
  });

  group('DisplayNameValidator.isPlaceholderDisplayName', () {
    test('treats Guest as placeholder', () {
      expect(DisplayNameValidator.isPlaceholderDisplayName('Guest'), isTrue);
      expect(DisplayNameValidator.isPlaceholderDisplayName(' guest '), isTrue);
    });

    test('does not flag real names', () {
      expect(DisplayNameValidator.isPlaceholderDisplayName('octocat'), isFalse);
    });
  });
}