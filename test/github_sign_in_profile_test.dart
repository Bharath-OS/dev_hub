import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/features/auth/data/datasource/remote/github_sign_in_completion.dart';
import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import 'package:dev_hub/shared/data/datasources/remote/github_api_data_source.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUserCredential extends Mock implements UserCredential {}

class _MockUser extends Mock implements User {}

class _MockAdditionalUserInfo extends Mock implements AdditionalUserInfo {}

class _MockOAuthCredential extends Mock implements OAuthCredential {}

class _FakeGitHubUserInfo implements UserInfo {
  _FakeGitHubUserInfo({
    required this.uid,
    this.email,
    this.displayName,
    this.photoURL,
  });

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  @override
  final String? photoURL;

  @override
  String get providerId => 'github.com';

  @override
  String? get phoneNumber => null;
}

class _FakeApiClient implements ApiClientInterface {
  _FakeApiClient(this._handler);

  final Future<Either<Failure, Response<dynamic>>> Function(ApiParams params)
  _handler;
  final List<ApiParams> requests = [];

  @override
  Future<Either<Failure, Response<dynamic>>> get(ApiParams params) {
    requests.add(params);
    return _handler(params);
  }

  @override
  Future<Either<Failure, Response<dynamic>>> post(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> put(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> patch(ApiParams params) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Response<dynamic>>> delete(ApiParams params) =>
      throw UnimplementedError();
}

Response<dynamic> _ok(String endpoint, dynamic data) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: endpoint),
    statusCode: 200,
    data: data,
  );
}

UserCredential _credential({
  required User user,
  AdditionalUserInfo? additionalUserInfo,
}) {
  final credential = _MockUserCredential();
  when(() => credential.user).thenReturn(user);
  when(() => credential.additionalUserInfo).thenReturn(additionalUserInfo);
  return credential;
}

_MockUser _firebaseUser({
  String uid = 'firebase-uid',
  String? email,
  String? displayName,
  String? photoURL,
  List<UserInfo> providerData = const [],
}) {
  final user = _MockUser();
  when(() => user.uid).thenReturn(uid);
  when(() => user.email).thenReturn(email);
  when(() => user.displayName).thenReturn(displayName);
  when(() => user.photoURL).thenReturn(photoURL);
  when(() => user.providerData).thenReturn(providerData);
  return user;
}

void main() {
  test('maps a GitHub sign-in when the Firebase email is null', () {
    final user = _firebaseUser(
      email: null,
      displayName: null,
      photoURL: null,
      providerData: [
        _FakeGitHubUserInfo(
          uid: '42',
          email: 'ada@example.com',
          displayName: 'ada',
          photoURL: 'https://example.com/ada.png',
        ),
      ],
    );
    final info = _MockAdditionalUserInfo();
    when(() => info.username).thenReturn('ada');
    when(() => info.profile).thenReturn({'id': 42, 'email': null});

    final model = UserModel.fromRemoteSource(
      credential: _credential(user: user, additionalUserInfo: info),
    );

    expect(model.id, 'firebase-uid');
    expect(model.githubId, 42);
    expect(model.githubUsername, 'ada');
    expect(model.email, 'ada@example.com');
    expect(model.avatarUrl, 'https://example.com/ada.png');
  });

  test('maps a GitHub sign-in when additional user info is null', () {
    final user = _firebaseUser(
      email: null,
      providerData: [
        _FakeGitHubUserInfo(
          uid: '99',
          email: 'grace@example.com',
          displayName: 'grace',
        ),
      ],
    );

    final model = UserModel.fromRemoteSource(
      credential: _credential(user: user),
    );

    expect(model.githubId, 99);
    expect(model.githubUsername, 'grace');
    expect(model.email, 'grace@example.com');
  });

  test('maps a GitHub sign-in when the provider profile is null', () {
    final user = _firebaseUser(
      email: null,
      providerData: [_FakeGitHubUserInfo(uid: '7', displayName: 'linus')],
    );
    final info = _MockAdditionalUserInfo();
    when(() => info.username).thenReturn(null);
    when(() => info.profile).thenReturn(null);

    final model = UserModel.fromRemoteSource(
      credential: _credential(user: user, additionalUserInfo: info),
    );

    expect(model.githubId, 7);
    expect(model.githubUsername, 'linus');
    expect(model.email, isEmpty);
  });

  test('reads the signed-in GitHub profile and primary email', () async {
    final client = _FakeApiClient((params) async {
      if (params.endpoint == '/user') {
        return right(
          _ok(params.endpoint, {
            'id': 42,
            'login': 'ada',
            'name': 'Ada Lovelace',
            'email': null,
            'avatar_url': 'https://example.com/ada.png',
          }),
        );
      }
      if (params.endpoint == '/user/emails') {
        return right(
          _ok(params.endpoint, [
            {'email': 'other@example.com', 'primary': false, 'verified': true},
            {'email': 'ada@example.com', 'primary': true, 'verified': true},
          ]),
        );
      }
      return left(ServerFailure());
    });

    final profile = await GithubApiDataSource(
      client: client,
    ).getSignedInProfile(accessToken: 'gh-token');

    final data = profile.getRight().toNullable()!;
    expect(data.githubId, 42);
    expect(data.login, 'ada');
    expect(data.name, 'Ada Lovelace');
    expect(data.email, 'ada@example.com');
    expect(data.avatarUrl, 'https://example.com/ada.png');
    expect(
      client.requests.every((request) => request.accessToken == 'gh-token'),
      isTrue,
    );
  });

  test('fills a missing GitHub email from the GitHub API', () async {
    final user = _firebaseUser(email: null, providerData: const []);
    final oauth = _MockOAuthCredential();
    when(() => oauth.accessToken).thenReturn('gh-token');
    final credential = _credential(user: user);
    when(() => credential.credential).thenReturn(oauth);

    final client = _FakeApiClient((params) async {
      if (params.endpoint == '/user') {
        return right(
          _ok(params.endpoint, {
            'id': 42,
            'login': 'ada',
            'name': 'Ada Lovelace',
            'email': null,
            'avatar_url': 'https://example.com/ada.png',
          }),
        );
      }
      return right(
        _ok(params.endpoint, [
          {'email': 'ada@example.com', 'primary': true, 'verified': true},
        ]),
      );
    });

    var signedOut = false;
    final model = await completeGitHubSignInProfile(
      credential: credential,
      githubApi: GithubApiDataSource(client: client),
      signOut: () async => signedOut = true,
    );

    expect(signedOut, isFalse);
    expect(model.githubId, 42);
    expect(model.githubUsername, 'ada');
    expect(model.email, 'ada@example.com');
    expect(model.displayName, 'Ada Lovelace');
  });

  test('signs out when GitHub still returns no usable id', () async {
    final user = _firebaseUser(email: null, providerData: const []);
    final oauth = _MockOAuthCredential();
    when(() => oauth.accessToken).thenReturn('gh-token');
    final credential = _credential(user: user);
    when(() => credential.credential).thenReturn(oauth);

    final client = _FakeApiClient((params) async => left(ServerFailure()));
    var signedOut = false;

    await expectLater(
      completeGitHubSignInProfile(
        credential: credential,
        githubApi: GithubApiDataSource(client: client),
        signOut: () async => signedOut = true,
      ),
      throwsException,
    );
    expect(signedOut, isTrue);
  });
}
