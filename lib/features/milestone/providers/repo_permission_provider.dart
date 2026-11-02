import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final getRepoPermissionUseCaseProvider = Provider<GetRepoPermissionUseCase>(
  (ref) => throw UnimplementedError(
    'getRepoPermissionUseCaseProvider not overridden',
  ),
);

/// Family key: `owner/repo|username` (GitHub full name + login).
String repoPermissionKey({
  required String orgNameWithRepoName,
  required String username,
}) =>
    '$orgNameWithRepoName|$username';

class RepoPermissionState {
  final String permission;
  final bool isLoading;
  final String? error;

  const RepoPermissionState({
    this.permission = '',
    this.isLoading = false,
    this.error,
  });

  /// GitHub Write / Maintain / Admin — can create/edit/delete milestones.
  bool get canManageMilestones {
    switch (permission) {
      case 'push':
      case 'write':
      case 'maintain':
      case 'admin':
        return true;
      default:
        return false;
    }
  }

  RepoPermissionState copyWith({
    String? permission,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return RepoPermissionState(
      permission: permission ?? this.permission,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final repoPermissionProvider = NotifierProvider.family<RepoPermissionNotifier,
    RepoPermissionState, String>(
  RepoPermissionNotifier.new,
);

class RepoPermissionNotifier extends Notifier<RepoPermissionState> {
  RepoPermissionNotifier(this.key);

  final String key;

  @override
  RepoPermissionState build() => const RepoPermissionState();

  (String orgNameWithRepoName, String username) get _parts {
    final sep = key.indexOf('|');
    if (sep < 0) return (key, '');
    return (key.substring(0, sep), key.substring(sep + 1));
  }

  Future<void> load() async {
    final (orgNameWithRepoName, username) = _parts;
    if (orgNameWithRepoName.isEmpty || username.isEmpty) {
      state = const RepoPermissionState(permission: '');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(getRepoPermissionUseCaseProvider).call(
          GetRepoPermissionParams(
            orgNameWithRepoName: orgNameWithRepoName,
            username: username,
          ),
        );
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        permission: '',
        error: failure.message,
      ),
      (permission) => state = state.copyWith(
        isLoading: false,
        permission: permission,
        clearError: true,
      ),
    );
  }
}
