import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/github_api_data_source.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Fills GitHub profile fields that Firebase leaves empty after sign-in.
///
/// When multiple accounts may share an email, Firebase does not copy the
/// provider email, name, or photo onto the user. The GitHub access token can
/// still load those fields.
Future<UserModel> completeGitHubSignInProfile({
  required UserCredential credential,
  required GithubApiDataSource githubApi,
  required Future<void> Function() signOut,
}) async {
  var user = UserModel.fromRemoteSource(credential: credential);
  final token = credential.credential?.accessToken?.trim() ?? '';
  final needsGitHubProfile =
      user.githubId <= 0 ||
      user.email.trim().isEmpty ||
      user.githubUsername.trim().isEmpty;

  if (needsGitHubProfile && token.isNotEmpty) {
    final profileResult = await githubApi.getSignedInProfile(
      accessToken: token,
    );
    final profile = profileResult.getRight().toNullable();
    if (profile != null) {
      user = user.copyWith(
        githubId: user.githubId > 0 ? user.githubId : profile.githubId,
        githubUsername: user.githubUsername.trim().isNotEmpty
            ? user.githubUsername
            : profile.login,
        displayName: user.displayName.trim().isNotEmpty
            ? user.displayName
            : (profile.name.isNotEmpty ? profile.name : profile.login),
        email: user.email.trim().isNotEmpty ? user.email : profile.email,
        avatarUrl: (user.avatarUrl?.trim().isNotEmpty ?? false)
            ? user.avatarUrl
            : profile.avatarUrl,
      );
    }
  }

  if (user.githubId <= 0) {
    await signOut();
    throw Exception('Authentication failed');
  }
  return user;
}
