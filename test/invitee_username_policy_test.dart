import 'package:dev_hub/features/membership/domain/invitee_username_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('valid GitHub usernames pass', () {
    expect(InviteeUsernamePolicy.isValidGithubUsername('arjun-dev'), isTrue);
    expect(InviteeUsernamePolicy.isValidGithubUsername('user123'), isTrue);
    expect(InviteeUsernamePolicy.isValidGithubUsername(''), isTrue);
  });

  test('invalid usernames and malformed emails fail', () {
    expect(InviteeUsernamePolicy.isValidGithubUsername('-bad'), isFalse);
    expect(InviteeUsernamePolicy.isValidGithubUsername('has space'), isFalse);
    expect(InviteeUsernamePolicy.isValidGithubUsername('not-an-email'), isFalse);
    expect(
      InviteeUsernamePolicy.isValidGithubUsername('person@example.com'),
      isTrue,
    );
    expect(InviteeUsernamePolicy.isValidGithubUsername('bad@'), isFalse);
  });
}