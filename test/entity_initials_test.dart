import 'package:dev_hub/core/utils/entity_initials.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('entityInitials', () {
    test('uses first letters of two words', () {
      expect(entityInitials('Test Workspace'), 'TW');
    });

    test('trims leading spaces', () {
      expect(entityInitials('  Test Workspace'), 'TW');
      expect(entityInitials('  Solo'), 'SO');
    });

    test('skips leading emoji', () {
      expect(entityInitials('🚀 Test Workspace'), 'TW');
      expect(entityInitials('🚀Rocket'), 'RO');
    });

    test('empty and whitespace fall back', () {
      expect(entityInitials(''), 'W');
      expect(entityInitials('   '), 'W');
      expect(entityInitials('🔥🔥', fallback: 'WS'), 'WS');
    });

    test('Malayalam / non-ASCII graphemes', () {
      // Malayalam vowel signs combine into the first grapheme (ക + ു → കു).
      expect(entityInitials('രവി കുമാർ'), 'രകു');
      expect(entityInitials('अजय शर्मा'), 'अश');
    });
  });
}
