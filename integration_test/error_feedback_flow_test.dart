import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart' hide AuthFailure;
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakeRepo implements StakeholderRepository {
  _FakeRepo(this._stream);

  final Stream<List<StakeholderEntity>> _stream;

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {}

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => _stream;
}

class _FakeDeliveryDatasource implements StakeholderInviteDeliveryDatasource {
  _FakeDeliveryDatasource(this._stream);

  final Stream<List<StakeholderInviteDelivery>> _stream;

  @override
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  }) => _stream;
}

UserEntity _admin() => UserEntity(
  id: 'firebase-admin',
  githubId: 42,
  githubUsername: 'admin',
  displayName: 'Admin',
  email: 'admin@example.com',
  avatarUrl: null,
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-test',
  name: 'Test Workspace',
  adminId: '42',
  adminUids: const ['42'],
  orgId: '1',
  githubOrgLogin: 'org',
  repositoryName: 'repo',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-out failure shows mapped error snackbar', (tester) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_admin()));
    when(
      () => auth.stream,
    ).thenAnswer((_) => Stream.value(AuthFailure(NetworkFailure().message)));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: auth,
          child: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    showAppError(context, NetworkFailure());
                  },
                  child: const Text('simulate-logout-fail'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('simulate-logout-fail'));
    await tester.pump();
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('image picker failure shows mapped error snackbar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  // Raw platform dump from image_picker — must not surface.
                  showAppError(
                    context,
                    Exception(
                      'PlatformException(photo_access_denied, '
                      'User denied access to the photo library, '
                      'null, null)',
                    ),
                  );
                },
                child: const Text('simulate-picker-fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('simulate-picker-fail'));
    await tester.pump();
    // Unrecognized picker dump → generic (no raw text).
    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.textContaining('PlatformException'), findsNothing);
  });

  testWidgets('GitHub launch failure shows error snackbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  showAppError(context, null, message: 'Could not open GitHub');
                },
                child: const Text('simulate-launch-fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('simulate-launch-fail'));
    await tester.pump();
    expect(find.text('Could not open GitHub'), findsOneWidget);
  });

  testWidgets('call failure shows error snackbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  showAppError(
                    context,
                    PermissionFailure(),
                    message: 'Could not accept the call',
                  );
                },
                child: const Text('simulate-call-fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('simulate-call-fail'));
    await tester.pump();
    expect(find.text('Could not accept the call'), findsOneWidget);
  });

  testWidgets('offline write timeout surfaces NetworkFailure', (tester) async {
    Object? caught;
    try {
      await withWriteTimeout(
        () => Future<void>.delayed(const Duration(seconds: 5)),
        timeout: const Duration(milliseconds: 30),
      );
    } catch (e) {
      caught = e;
    }
    expect(caught, isA<NetworkFailure>());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(context, caught),
                child: const Text('show-timeout'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('show-timeout'));
    await tester.pump();
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('invite delivery failed shows snackbar and Resend', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_admin()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final repo = _FakeRepo(
      Stream.value([
        StakeholderEntity(
          id: 'stk-mail',
          email: 'pending@example.com',
          status: StakeholderStatus.pending,
          inviteToken: 'tok',
          workspaceName: 'Test',
          invitedBy: 'uid',
          invitedAt: DateTime.now().subtract(const Duration(minutes: 1)),
          lastNotifiedAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ]),
    );

    final deliveries = StreamController<List<StakeholderInviteDelivery>>();
    addTearDown(deliveries.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchStakeholdersUseCaseProvider.overrideWithValue(
            WatchStakeholdersUseCase(repo),
          ),
          inviteStakeholdersUseCaseProvider.overrideWithValue(
            InviteStakeholdersUseCase(repo),
          ),
          reinviteStakeholderUseCaseProvider.overrideWithValue(
            ReinviteStakeholderUseCase(repo),
          ),
          stakeholderInviteDeliveryDatasourceProvider.overrideWithValue(
            _FakeDeliveryDatasource(deliveries.stream),
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: auth,
          child: MaterialApp(
            home: WorkspaceStakeholdersScreen(workspace: _workspace()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    deliveries.add([
      StakeholderInviteDelivery(
        stakeholderId: 'stk-mail',
        status: StakeholderInviteDeliveryStatus.failed,
        reason: 'Email authentication failed',
        updatedAt: DateTime.utc(2026, 6, 1),
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Failed'), findsWidgets);
    expect(find.text('Resend'), findsOneWidget);
    expect(find.textContaining('Invite email failed'), findsOneWidget);
  });
}
