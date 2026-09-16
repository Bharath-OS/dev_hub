import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceDisplayState;
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_detail_app_bar.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_milestone_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_stats_row.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_tabs.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_teams_section.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkspaceDetailScreen extends StatefulWidget {
  final String workspaceId;

  const WorkspaceDetailScreen({
    super.key,
    required this.workspaceId,
  });

  @override
  State<WorkspaceDetailScreen> createState() => _WorkspaceDetailScreenState();
}

class _WorkspaceDetailScreenState extends State<WorkspaceDetailScreen> {
  int _selectedTabIndex = 0;
  bool _isDeleting = false;

  void _onTabSelected(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WorkspaceActionBloc, WorkspaceActionState>(
      listener: (context, actionState) {
        if (actionState is WorkspaceDeletingState) {
          _isDeleting = true;
        } else if (actionState is WorkspaceDeletedState) {
          if (_isDeleting) {
            _isDeleting = false;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Workspace deleted successfully'),
                backgroundColor: AppColors.success,
              ),
            );
            Navigator.of(context).pop();
          }
        } else if (actionState is WorkspaceActionFailure) {
          if (_isDeleting) {
            _isDeleting = false;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(actionState.error),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      },
      child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
        builder: (context, state) {
          if (state is WorkspaceLoadingState) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (state is WorkspaceFailure) {
            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              body: Center(
                child: Text('Error loading workspace: ${state.error}'),
              ),
            );
          }

          if (state is WorkspaceDisplayState) {
            final workspaceIndex = state.workspaces.indexWhere(
              (w) => w.id == widget.workspaceId,
            );

            if (workspaceIndex == -1) {
              return Scaffold(
                backgroundColor: AppColors.background,
                appBar: AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                body: const Center(
                  child: Text('Workspace not found'),
                ),
              );
            }

            final workspace = state.workspaces[workspaceIndex];

            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: WorkspaceDetailAppBar(workspace: workspace),
              body: Column(
                children: [
                  WorkspaceTabs(
                    selectedIndex: _selectedTabIndex,
                    onTabSelected: _onTabSelected,
                  ),
                  Expanded(
                    child: _buildTabContent(workspace),
                  ),
                ],
              ),
              bottomNavigationBar: CustomNavBar(
                currentIndex: 0,
                onTap: (index) {
                  if (index != 0) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            );
          }

          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }

  Widget _buildTabContent(WorkspaceEntity workspace) {
    switch (_selectedTabIndex) {
      case 0:
        return _buildOverviewTab(workspace);
      case 1:
        return _buildPlaceholderTab('Teams Tab');
      case 2:
        return _buildPlaceholderTab('Tasks Tab');
      case 3:
        return _buildPlaceholderTab('Activity Tab');
      default:
        return _buildOverviewTab(workspace);
    }
  }

  Widget _buildOverviewTab(WorkspaceEntity workspace) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceOverallProgressCard(progress: 0.65),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceStatsRow(
            teamCount: workspace.numberOfTeams,
            developerCount: workspace.members.length,
            taskCount: 0,
            openPRCount: 0,
          ),
          const SizedBox(height: AppSpacing.lg),
          const WorkspaceMilestoneCard(),
          const SizedBox(height: AppSpacing.lg),
          const WorkspaceTeamsSection(),
          const SizedBox(height: AppSpacing.lg),
          WorkspaceQuickActionsGrid(workspace: workspace),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildPlaceholderTab(String tabName) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.tab,
            size: 48,
            color: AppColors.secondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            tabName,
            style: AppTextStyles.title.copyWith(
              color: AppColors.headingTextColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Content for $tabName will appear here',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
