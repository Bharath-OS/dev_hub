import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart' show Failure;
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/domain/repository/auth_repository.dart';
import 'package:dev_hub/features/auth/domain/repository/org_repository.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/auth_logout_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/auth_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/check_log_in_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/auth_usecases/get_current_user_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/org_usecases/fetch_user_orgs_usecase.dart';
import 'package:dev_hub/features/auth/domain/usecases/org_usecases/update_organization_usecase.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/auth/presentation/pages/splash_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockOrgRepository extends Mock implements OrgRepository {}

final _user = UserEntity(
  id: 'uid-1',
  githubId: 42,
  githubUsername: 'owner',
  displayName: 'Owner',
  avatarUrl: '',
  email: 'owner@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
);

void main() {
  late _MockAuthRepository repo;
  late Completer<Either<Failure, UserEntity?>> restore;
  late AuthBloc bloc;

  void setUpBloc() {
    repo = _MockAuthRepository();
    restore = Completer();
    when(() => repo.getCurrentUser()).thenAnswer((_) => restore.future);
    when(() => repo.isLoggedIn()).thenAnswer((_) async => true);
    final orgs = _MockOrgRepository();
    bloc = AuthBloc(
      AuthUseCase(repo),
      FetchUserOrgsUseCase(orgs),
      GetCurrentUserUseCase(repo),
      UpdateOrganizationUseCase(orgs),
      CheckLogInUsecase(repo),
      AuthLogoutUseCase(repo),
    );
  }

  Future<void> pumpSplash(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: AppRoutePaths.splash,
      routes: [
        GoRoute(
          path: AppRoutePaths.splash,
          builder: (_, _) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutePaths.homeWorkspaces,
          builder: (_, _) => const Text('home'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
  }

  test('overlapping session checks share one restore', () async {
    setUpBloc();
    addTearDown(bloc.close);

    bloc
      ..add(AuthCheckSession())
      ..add(AuthCheckSession());
    await Future<void>.delayed(Duration.zero);
    verify(() => repo.getCurrentUser()).called(1);

    restore.complete(right(_user));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state, isA<AuthSessionRestored>());

    bloc.add(AuthCheckSession());
    await Future<void>.delayed(Duration.zero);
    verify(() => repo.getCurrentUser()).called(1);
  });

  testWidgets('splash waits for a slow restore already in progress', (
    tester,
  ) async {
    setUpBloc();
    bloc.add(AuthCheckSession());
    await pumpSplash(tester);
    await tester.pump(const Duration(seconds: 4));

    restore.complete(right(_user));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    verify(() => repo.getCurrentUser()).called(1);
  });

  testWidgets('splash does not restore again while leaving', (tester) async {
    setUpBloc();
    bloc.add(AuthCheckSession());
    await pumpSplash(tester);
    await tester.pump(const Duration(milliseconds: 2950));

    restore.complete(right(_user));
    await tester.idle();
    // The timer fires before the next frame removes splash.
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(bloc.state, isA<AuthSessionRestored>());
    verify(() => repo.getCurrentUser()).called(1);
  });
}
