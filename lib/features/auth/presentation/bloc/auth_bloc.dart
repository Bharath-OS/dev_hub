import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/auth/domain/org_load_failure_messages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases/auth_logout_usecase.dart';
import '../../domain/usecases/auth_usecases/auth_usecase.dart';
import '../../domain/usecases/auth_usecases/check_log_in_usecase.dart';
import '../../domain/usecases/auth_usecases/get_current_user_usecase.dart';
import '../../domain/usecases/org_usecases/fetch_user_orgs_usecase.dart';
import '../../domain/usecases/org_usecases/update_organization_usecase.dart';
part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthUseCase _authUseCase;
  final FetchUserOrgsUseCase _fetchUserOrgsUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final UpdateOrganizationUseCase _updateOrganizationUseCase;
  final CheckLogInUsecase _checkLogin;
  final AuthLogoutUseCase _logout;
  bool _checkingSession = false;

  AuthBloc(
    this._authUseCase,
    this._fetchUserOrgsUseCase,
    this._getCurrentUserUseCase,
    this._updateOrganizationUseCase,
    this._checkLogin,
    this._logout,
  ) : super(AuthInitial()) {
    on<AuthSignUp>((event, emit) async {
      emit(AuthLoading());
      final result = await _authUseCase.call(null);
      result.fold(
        (failure) => emit(AuthFailure(failureMessage(failure))),
        (user) => emit(AuthSuccess(user)),
      );
    });

    on<AuthOrgVerification>((event, emit) async {
      emit(AuthOrgVerifying(event.user));
      final result = await _fetchUserOrgsUseCase.call(event.user);
      await result.fold(
        (failure) async =>
            emit(AuthOrgError(orgLoadFailureMessage(failure), event.user)),
        (user) async {
          final allOrgs = user.allOrganizations;
          if (allOrgs == null || allOrgs.isEmpty) {
            emit(AuthNoOrganization(user));
            return;
          }

          final hasCurrent = _hasCurrentOrganization(user);
          final currentStillListed =
              hasCurrent && _containsCurrentOrganization(user, allOrgs);

          if (allOrgs.length > 1 || (hasCurrent && !currentStillListed)) {
            emit(AuthOrgSuccess(user));
            return;
          }

          if (hasCurrent && currentStillListed) {
            _emitCurrentOrganization(emit, user);
            return;
          }

          final result = await _updateOrganizationUseCase.call(
            UpdateOrgParams(user: user, selectedOrg: allOrgs.first),
          );
          await result.fold(
            (failure) async =>
                emit(AuthOrgError('Failed to select an Organization', user)),
            (currentUser) async => _emitCurrentOrganization(emit, currentUser),
          );
        },
      );
    });

    on<AuthCheckSession>((event, emit) async {
      // Bloc runs handlers concurrently. A second restore could finish after
      // the first opened home and drop the session from under it.
      if (_checkingSession) return;
      _checkingSession = true;
      try {
        emit(AuthSessionChecking());
        final result = await _getCurrentUserUseCase.call(NoParams());
        await result.fold((failure) async => emit(AuthSessionNotFound()), (
          user,
        ) async {
          if (user == null) {
            emit(AuthSessionNotFound());
          } else {
            final isLoggedIn = await _checkLogin.call(NoParams());
            if (isLoggedIn) {
              emit(AuthSessionRestored(user));
            } else {
              emit(AuthSuccess(user));
            }
          }
        });
      } finally {
        _checkingSession = false;
      }
    });

    on<AuthUpdateOrganization>((event, emit) async {
      emit(AuthOrgUpdating());
      final result = await _updateOrganizationUseCase.call(
        UpdateOrgParams(user: event.user, selectedOrg: event.selectedOrg),
      );
      result.fold(
        (failure) => emit(
          AuthOrgUpdateFailure(orgLoadFailureMessage(failure), event.user),
        ),
        (updatedUser) => emit(AuthOrgUpdateSuccess(updatedUser)),
      );
    });

    on<AuthLogOut>((event, emit) async {
      final result = await _logout.call(NoParams());
      result.fold(
        (error) => emit(AuthFailure(failureMessage(error))),
        (_) => emit(AuthLogoutSuccess()),
      );
    });

    on<AuthLocalProfilePatched>((event, emit) {
      final current = state;
      if (current is! AuthenticatedState) return;

      final updatedUser = current.user.copyWith(
        displayName: event.displayName ?? current.user.displayName,
        avatarUrl: event.avatarUrl ?? current.user.avatarUrl,
      );
      emit(_authenticatedStateWithUser(current, updatedUser));
    });
  }

  bool _hasCurrentOrganization(UserEntity user) {
    final id = user.currentOrganizationId?.trim() ?? '';
    final login = user.currentOrganizationLogin?.trim() ?? '';
    return id.isNotEmpty || login.isNotEmpty;
  }

  bool _containsCurrentOrganization(
    UserEntity user,
    List<GitHubOrgInfo> organizations,
  ) {
    final id = user.currentOrganizationId?.trim() ?? '';
    final login = user.currentOrganizationLogin?.trim().toLowerCase() ?? '';
    return organizations.any((org) {
      if (id.isNotEmpty && org.id == id) return true;
      return login.isNotEmpty && org.login.toLowerCase() == login;
    });
  }

  void _emitCurrentOrganization(Emitter<AuthState> emit, UserEntity user) {
    final role =
        user.currentRole?.toLowerCase() ??
        user.allOrganizations?.first.role?.toLowerCase();
    if (role == 'member') {
      emit(AuthOrgMember(user));
    } else {
      emit(AuthOrgAdminSuccess(user));
    }
  }

  /// Re-emits the same authenticated subtype so route/role listeners stay stable.
  AuthenticatedState _authenticatedStateWithUser(
    AuthenticatedState current,
    UserEntity user,
  ) {
    return switch (current) {
      AuthSuccess() => AuthSuccess(user),
      AuthOrgSuccess() => AuthOrgSuccess(user),
      AuthOrgAdminSuccess() => AuthOrgAdminSuccess(user),
      AuthOrgMember() => AuthOrgMember(user),
      AuthSessionRestored() => AuthSessionRestored(user),
      AuthOrgUpdateSuccess() => AuthOrgUpdateSuccess(user),
      AuthOrgUpdateFailure(:final message) => AuthOrgUpdateFailure(
        message,
        user,
      ),
      // AuthenticatedState is abstract (not sealed); keep a safe fallback.
      AuthenticatedState() => AuthSessionRestored(user),
    };
  }
}
