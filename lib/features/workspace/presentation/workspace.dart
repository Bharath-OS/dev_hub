import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_filter_chips.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_search_bar.dart';
import 'package:flutter/material.dart';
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
  UserEntity? user;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      user = authState.user;
      debugPrint('Here is the user: ${user!.currentRole}');
    }
    if (user != null) {
      context.read<WorkspaceBloc>().add(WatchWorkspacesEvent(user!.githubId.toString()));
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocListener<WorkspaceActionBloc, WorkspaceActionState>(
          listener: (context, state) {
            if (state is WorkspaceDeletingState) {
              _deleteInProgress = true;
            } else if (state is WorkspaceDeletedState) {
              _deleteInProgress = false;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Workspace deleted successfully!'),
                  backgroundColor: AppColors.success,
                ),
              );
            } else if (state is WorkspaceActionFailure) {
              if (_deleteInProgress) {
                _deleteInProgress = false;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.error),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            } else {
              _deleteInProgress = false;
            }
          },
          child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
            builder: (context, state) {
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const WorkspaceSearchBar(),
                        const SizedBox(height: 12),
                        WorkspaceFilterChips(
                          showOwned: !AccessControl.isOrgMember(user?.currentRole),
                        ),
                        const SizedBox(height: 16),
                      ]),
                    ),
                  ),
                  if (state is WorkspaceLoadingState)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state is WorkspaceDisplayState)
                    state.workspaces.isEmpty
                        ? SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                textAlign: TextAlign.center,
                                AccessControl.isOrgMember(user!.currentRole)
                                    ? 'No Workspaces found. Inform the team lead or the admin to invite you to any workspaces.'
                                    : 'No workspaces found. Create one to start.',
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final workspace = state.workspaces[index];
                              return Column(
                                children: [
                                  WorkspaceCard(
                                    workspace: workspace,
                                    userRole: user!.currentRole ?? 'member',
                                    userId: user!.githubId.toString(),
                                    gitHubUsername: user!.githubUsername,
                                  ),
                                  const Divider(
                                    height: 1,
                                    indent: 76,
                                    color: AppColors.border,
                                  ),
                                ],
                              );
                            }, childCount: state.workspaces.length),
                          )
                  else if (state is WorkspaceFailure)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: Text('Error: ${state.error}')),
                    )
                  else
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text('Start watching workspaces...'),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
      floatingActionButton: AccessControl.isOrgAdmin(user?.currentRole)
          ? FloatingActionButton(
              onPressed: _showCreateWorkspaceBottomSheet,
              backgroundColor: AppColors.primaryContainer,
              shape: const CircleBorder(),
              child: const Icon(Icons.add, color: AppColors.white, size: 28),
            )
          : null,
    );
  }
}
