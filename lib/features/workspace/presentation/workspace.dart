import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/layout/main_shell_scroll_padding.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/current_organization_workspaces.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/subscription/presentation/widgets/upgrade_to_pro_banner.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_filter_chips.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_search_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../shared/presentation/widgets/custom_bottom_sheet.dart';

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  bool _deleteInProgress = false;
  bool _leaveInProgress = false;
  UserEntity? user;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';
  String? _profileError;

  @override
  void initState() {
    super.initState();
    user = userFromAuthState(context.read<AuthBloc>().state);
    _watchWorkspaces(rebuild: false);
  }

  bool get _sessionStillRestoring {
    final state = context.read<AuthBloc>().state;
    return state is AuthInitial ||
        state is AuthLoading ||
        state is AuthSessionChecking ||
        state is AuthOrgUpdating ||
        state is AuthLogoutSuccess;
  }

  void _retry() {
    if (user == null) {
      if (!_sessionStillRestoring) {
        context.read<AuthBloc>().add(AuthCheckSession());
      }
      return;
    }
    _watchWorkspaces();
  }

  void _watchWorkspaces({bool rebuild = true}) {
    final githubId = user?.githubId ?? 0;
    if (githubId <= 0) {
      // Wait for session restore before flashing a profile-id error.
      if (_sessionStillRestoring || user == null) {
        if (_profileError != null) {
          if (rebuild && mounted) {
            setState(() => _profileError = null);
          } else {
            _profileError = null;
          }
        }
        return;
      }
      const message =
          'This account is signed in, but its GitHub profile id is missing. '
          'Sign out and sign in again with the GitHub account that was invited.';
      if (rebuild && mounted) {
        setState(() => _profileError = message);
      } else {
        _profileError = message;
      }
      return;
    }
    if (_profileError != null) {
      if (rebuild && mounted) {
        setState(() => _profileError = null);
      } else {
        _profileError = null;
      }
    }
    context.read<WorkspaceBloc>().add(
      WatchWorkspacesEvent(githubId.toString()),
    );
  }

  Future<void> _refreshWorkspaces() async {
    _retry();
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showCreateWorkspaceBottomSheet() {
    CustomBottomSheet.show(
      context: context,
      child: const WorkspaceManagementBottomSheet(
        title: 'Create Workspace',
        description:
            'Set up your workspace and connect it with a project repository.',
        isEditing: false,
      ),
    );
  }

  bool get _canCreate => AccessControl.isOrgAdmin(user?.currentRole);
  bool get _isOrgMember => AccessControl.isOrgMember(user?.currentRole);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      floatingActionButton: _canCreate
          ? FloatingActionButton.extended(
              onPressed: _showCreateWorkspaceBottomSheet,
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: AppColors.onPrimaryFillOf(context),
              elevation: 2,
              icon: const Icon(Icons.add, size: 22),
              label: Text(
                'New workspace',
                style: AppTextStyles.button.copyWith(
                  color: AppColors.onPrimaryFillOf(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: BlocListener<WorkspaceActionBloc, WorkspaceActionState>(
          listener: (context, state) {
            if (state is WorkspaceDeletingState) {
              _deleteInProgress = true;
            } else if (state is WorkspaceDeletedState) {
              _deleteInProgress = false;
              showAppSuccess(context, 'Workspace deleted successfully!');
            } else if (state is LeftFromTheWorkspaceState) {
              // Only snack when this route is current (leave from list card).
              // Detail/info own the snackbar when leave starts there.
              if (ModalRoute.of(context)?.isCurrent ?? false) {
                showAppSuccess(context, 'Left workspace');
              }
              _leaveInProgress = false;
            } else if (state is WorkspaceActionFailure) {
              if (_deleteInProgress) {
                _deleteInProgress = false;
                // Bloc already mapped via failureMessage; pass as message so
                // remapping a friendly string does not fall back to generic.
                showAppError(context, state.error, message: state.error);
              } else if ((ModalRoute.of(context)?.isCurrent ?? false) &&
                  _leaveInProgress) {
                _leaveInProgress = false;
                showAppError(context, state.error, message: state.error);
              }
            } else if (state is! WorkspaceActionLoading) {
              _deleteInProgress = false;
              _leaveInProgress = false;
            }
          },
          child: BlocListener<AuthBloc, AuthState>(
            listener: (context, authState) {
              final sessionUser = userFromAuthState(authState);
              if (sessionUser == null) {
                // A session re-check or a failed sign-out carries no user but
                // leaves the current session in place.
                if (authState is AuthLogoutSuccess ||
                    authState is AuthSessionNotFound) {
                  user = null;
                }
                setState(() {});
                return;
              }
              setState(() => user = sessionUser);
              // Re-attempt watch whenever auth settles so a late githubId
              // restore does not leave the "profile id missing" flash.
              _watchWorkspaces();
            },
            child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
              builder: (context, state) {
                final sessionUser = user;
                final githubId = '${sessionUser?.githubId ?? ''}';
                final orgWorkspaces = state is WorkspaceDisplayState
                    ? workspacesForCurrentOrganization(
                        workspaces: state.workspaces,
                        currentOrganizationId:
                            sessionUser?.currentOrganizationId,
                        currentOrganizationLogin:
                            sessionUser?.currentOrganizationLogin,
                      )
                    : const <WorkspaceEntity>[];
                final workspaces = state is WorkspaceDisplayState
                    ? orgWorkspaces.where((w) {
                        final matchesQuery =
                            _query.isEmpty ||
                            w.name.toLowerCase().contains(_query) ||
                            w.repositoryName.toLowerCase().contains(_query);
                        if (!matchesQuery) return false;
                        final owned =
                            w.adminId == githubId ||
                            w.adminUids.contains(githubId);
                        if (_filter == 'Owned') return owned;
                        if (_filter == 'Joined') return !owned;
                        return true;
                      }).toList()
                    : const <WorkspaceEntity>[];

                return RefreshIndicator(
                  color: AppColors.accentOf(context),
                  onRefresh: _refreshWorkspaces,
                  child: CustomScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Container(
                          width: double.infinity,
                          color: AppColors.cardOf(context),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              WorkspaceSearchBar(
                                controller: _searchController,
                                onChanged: (value) {
                                  setState(() {
                                    _query = value.trim().toLowerCase();
                                  });
                                },
                              ),
                              const SizedBox(height: AppSpacing.sm + 4),
                              WorkspaceFilterChips(
                                showOwned: !_isOrgMember,
                                onFilterSelected: (filter) {
                                  setState(() => _filter = filter);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: UpgradeToProBanner()),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacing.sm),
                      ),
                      if (_profileError != null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _WorkspaceErrorState(
                            message: _profileError!,
                            onRetry: _watchWorkspaces,
                          ),
                        )
                      else if (sessionUser == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _sessionStillRestoring
                              ? const _WorkspaceLoadingState()
                              : _WorkspaceErrorState(
                                  message:
                                      'Your session could not be restored. '
                                      'Check your connection and try again.',
                                  onRetry: _retry,
                                ),
                        )
                      else if (state is WorkspaceLoadingState)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _WorkspaceLoadingState(),
                        )
                      else if (state is WorkspaceDisplayState)
                        workspaces.isEmpty
                            ? SliverFillRemaining(
                                hasScrollBody: false,
                                child: _WorkspaceEmptyState(
                                  isOrgMember: _isOrgMember,
                                  isFiltered:
                                      _query.isNotEmpty || _filter != 'All',
                                  canCreate: _canCreate,
                                  onCreate: _showCreateWorkspaceBottomSheet,
                                  onClearSearch: _query.isEmpty
                                      ? null
                                      : () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                ),
                              )
                            : _WorkspaceListSliver(
                                workspaces: workspaces,
                                userRole: sessionUser.currentRole ?? 'member',
                                userId: sessionUser.githubId.toString(),
                                gitHubUsername: sessionUser.githubUsername,
                                onLeaveRequested: () {
                                  _leaveInProgress = true;
                                },
                              )
                      else if (state is WorkspaceFailure)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _WorkspaceErrorState(
                            message: state.error,
                            onRetry: _watchWorkspaces,
                          ),
                        )
                      else
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _WorkspaceLoadingState(),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

int _workspaceListColumns(double width) {
  if (width >= 1280) return 3;
  if (width >= 768) return 2;
  return 1;
}

class _WorkspaceListSliver extends StatelessWidget {
  final List<WorkspaceEntity> workspaces;
  final String userRole;
  final String userId;
  final String gitHubUsername;
  final VoidCallback onLeaveRequested;

  const _WorkspaceListSliver({
    required this.workspaces,
    required this.userRole,
    required this.userId,
    required this.gitHubUsername,
    required this.onLeaveRequested,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = _workspaceListColumns(width);
    // Clear bottom nav; add FAB height when Create is shown (safe area already
    // included in mainShellScrollBottomPadding).
    final bottomPad =
        mainShellScrollBottomPadding(context) +
        (AccessControl.isOrgAdmin(userRole)
            ? AppHeights.fabHeight + AppSpacing.md
            : 0);

    if (columns == 1) {
      return SliverPadding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          bottomPad,
        ),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final workspace = workspaces[index];
            final isLast = index == workspaces.length - 1;
            return Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.vertical(
                  top: index == 0
                      ? const Radius.circular(AppRadius.md)
                      : Radius.zero,
                  bottom: isLast
                      ? const Radius.circular(AppRadius.md)
                      : Radius.zero,
                ),
                border: Border(
                  top: index == 0
                      ? BorderSide(color: AppColors.borderOf(context))
                      : BorderSide.none,
                  left: BorderSide(color: AppColors.borderOf(context)),
                  right: BorderSide(color: AppColors.borderOf(context)),
                  bottom: BorderSide(color: AppColors.borderOf(context)),
                ),
              ),
              child: Column(
                children: [
                  WorkspaceCard(
                    key: ValueKey(workspace.id),
                    workspace: workspace,
                    userRole: userRole,
                    userId: userId,
                    gitHubUsername: gitHubUsername,
                    onLeaveRequested: onLeaveRequested,
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      indent: 76,
                      color: AppColors.borderOf(context),
                    ),
                ],
              ),
            );
          }, childCount: workspaces.length),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, bottomPad),
      sliver: SliverToBoxAdapter(
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: workspaces.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: columns >= 3 ? 2.35 : 2.1,
          ),
          itemBuilder: (context, index) {
            final workspace = workspaces[index];
            return DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: AppRadius.mdBorderRadius,
                border: Border.all(color: AppColors.borderOf(context)),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadowSoft,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: WorkspaceCard(
                key: ValueKey(workspace.id),
                workspace: workspace,
                userRole: userRole,
                userId: userId,
                gitHubUsername: gitHubUsername,
                onLeaveRequested: onLeaveRequested,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WorkspaceLoadingState extends StatelessWidget {
  const _WorkspaceLoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.accentOf(context)),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Loading workspaces…',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _WorkspaceErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.errorContainerOf(context),
              borderRadius: AppRadius.mdBorderRadius,
            ),
            child: Icon(
              Icons.error_outline,
              color: AppColors.errorOf(context),
              size: 32,
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Text(
            'Couldn’t load workspaces',
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            _friendlyWorkspaceError(message),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: AppColors.onPrimaryFillOf(context),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

String _friendlyWorkspaceError(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('permission-denied') ||
      lower.contains('permission_denied')) {
    return 'This GitHub account is signed in, but Firestore blocked the workspace list. '
        'Use the same GitHub account that was invited, then pull down to refresh. '
        'If you are a developer, ask a workspace admin to invite this account.';
  }
  return message;
}

class _WorkspaceEmptyState extends StatelessWidget {
  final bool isOrgMember;
  final bool isFiltered;
  final bool canCreate;
  final VoidCallback onCreate;
  final VoidCallback? onClearSearch;

  const _WorkspaceEmptyState({
    required this.isOrgMember,
    required this.isFiltered,
    required this.canCreate,
    required this.onCreate,
    this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final title = isFiltered
        ? 'No matching workspaces'
        : (isOrgMember ? 'No workspaces yet' : 'Create your first workspace');
    final body = isFiltered
        ? 'Try a different name or clear the search to see all workspaces.'
        : (isOrgMember
              ? 'Ask a workspace admin or team lead to invite you to a project hub.'
              : 'Connect a GitHub repository and start organizing teams and milestones.');

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.pillOf(context),
              borderRadius: AppRadius.lgBorderRadius,
            ),
            child: Icon(
              isFiltered ? Icons.search_off_rounded : Icons.workspaces_outline,
              color: AppColors.accentOf(context),
              size: 34,
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.headingOf(context),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: AppTextStyles.bodyCompact.copyWith(
              color: AppColors.mutedOf(context),
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.lg),
          if (isFiltered && onClearSearch != null)
            OutlinedButton(
              onPressed: onClearSearch,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.linkOf(context),
                side: BorderSide(color: AppColors.borderOf(context)),
                minimumSize: const Size(160, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.mdBorderRadius,
                ),
              ),
              child: const Text('Clear search'),
            )
          else if (canCreate)
            FilledButton.icon(
              onPressed: onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(context),
                foregroundColor: AppColors.onPrimaryFillOf(context),
                minimumSize: const Size(200, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.mdBorderRadius,
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Create workspace'),
            ),
        ],
      ),
    );
  }
}
