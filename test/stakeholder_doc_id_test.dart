import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stakeholderDocIdForEmail is stable and case-insensitive', () {
    expect(
      stakeholderDocIdForEmail('User@Example.com'),
      stakeholderDocIdForEmail('user@example.com'),
    );
    expect(stakeholderDocIdForEmail('a@b.com'), startsWith('e_'));
    expect(stakeholderDocIdForEmail('a@b.com'), isNot(contains('@')));
  });
}
