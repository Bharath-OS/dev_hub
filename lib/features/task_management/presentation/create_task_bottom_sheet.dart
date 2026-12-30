import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/task_management/domain/create_task_form_rules.dart';
import 'package:dev_hub/features/task_management/domain/create_task_github_option.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/task_permissions.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Content for [CustomBottomSheet] — create or edit a GitHub-issue-backed task.
class CreateTaskBottomSheet extends ConsumerStatefulWidget {
  final TeamEntity team;
  final TasksEntity? task;

  const CreateTaskBottomSheet({super.key, required this.team, this.task});

  bool get isEditing => task != null;

  @override
  ConsumerState<CreateTaskBottomSheet> createState() =>
      _CreateTaskBottomSheetState();
}

class _CreateTaskBottomSheetState extends ConsumerState<CreateTaskBottomSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final GlobalKey _titleFieldKey = GlobalKey();
  final GlobalKey _assigneesFieldKey = GlobalKey();

  final List<MemberEntity> _selectedAssignees = [];
  TaskPriority _selectedPriority = TaskPriority.high;
  String? _selectedMilestoneId;
  DateTime? _selectedDueDate;
  bool _createGitHubIssue = false;
  String? _titleError;
  String? _assigneeError;

  bool get _hasLinkedRepo =>
      widget.team.resolvedOwner.isNotEmpty &&
      widget.team.resolvedRepo.isNotEmpty;

  bool _isGitHubAppReady({required bool watch}) {
    final async = watch
        ? ref.watch(githubAppInstallationProvider(widget.team.workspaceId))
        : ref.read(githubAppInstallationProvider(widget.team.workspaceId));
    final installation = async.value ?? const GitHubAppInstallationEntity();
    return installation.isConnectedForSync;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.task;
    _createGitHubIssue = CreateTaskGitHubOption.defaultChecked(
      hasLinkedRepo: _hasLinkedRepo,
      githubAppReady: false,
    );
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _selectedPriority = existing.priority;
      _selectedMilestoneId = existing.milestoneId;
      _selectedDueDate = existing.dueDate;
      _selectedAssignees.addAll(existing.assignees);
    }

    final milestonesState = context.read<WatchMilestonesBloc>().state;
    if (milestonesState is! WatchMilestonesLoaded ||
        milestonesState.workspaceId != widget.team.workspaceId) {
      context.read<WatchMilestonesBloc>().add(
        WatchAllMilestonesEvent(widget.team.workspaceId),
      );
    }

    TaskPermissions.ensureMembers(context, widget.team.workspaceId);
    if (existing != null) {
      _syncAssigneesFromMembers(
        TaskPermissions.members(context, widget.team.workspaceId),
      );
    }
  }

  /// Prefer live workspace members when editing so avatar/uid stay current.
  void _syncAssigneesFromMembers(List<MemberEntity> members) {
    if (_selectedAssignees.isEmpty) return;
    final byLogin = {
      for (final m in members) m.githubUsername.toLowerCase(): m,
    };
    // Assignees missing from the member list stay assigned.
    final matched = [
      for (final a in _selectedAssignees)
        byLogin[a.githubUsername.toLowerCase()] ?? a,
    ];
    setState(() {
      _selectedAssignees
        ..clear()
        ..addAll(matched);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _scrollToFirstInvalidField({
    required bool titleInvalid,
    required bool assigneesInvalid,
  }) async {
    final targetKey = titleInvalid
        ? _titleFieldKey
        : (assigneesInvalid ? _assigneesFieldKey : null);
    final ctx = targetKey?.currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        alignment: 0.1,
        curve: Curves.easeOut,
      );
    }
    if (titleInvalid && mounted) {
      _titleFocus.requestFocus();
    }
  }

  void _toggleAssignee(MemberEntity member) {
    setState(() {
      final index = _selectedAssignees.indexWhere(
        (m) =>
            m.uid == member.uid ||
            m.githubUsername.toLowerCase() ==
                member.githubUsername.toLowerCase(),
      );
      if (index >= 0) {
        _selectedAssignees.removeAt(index);
      } else {
        _selectedAssignees.add(member);
      }
      _assigneeError = CreateTaskFormRules.assigneesValidationMessage(
        _selectedAssignees.length,
      );
    });
  }

  Future<void> _onSubmit() async {
    final editing = widget.task;
    if (editing != null &&
        !TaskPermissions.ensureCanEdit(
          context,
          team: widget.team,
          task: editing,
        )) {
      return;
    }
    final titleError = CreateTaskFormRules.titleValidationMessage(
      _titleController.text,
    );
    final assigneeError = CreateTaskFormRules.assigneesValidationMessage(
      _selectedAssignees.length,
    );
    setState(() {
      _titleError = titleError;
      _assigneeError = assigneeError;
    });
    if (titleError != null || assigneeError != null) {
      await _scrollToFirstInvalidField(
        titleInvalid: titleError != null,
        assigneesInvalid: assigneeError != null,
      );
      return;
    }

    final team = widget.team;
    final owner = team.resolvedOwner;
    final repo = team.resolvedRepo;
    final appReady = _isGitHubAppReady(watch: false);
    final createGitHubIssue = widget.isEditing
        ? (widget.task?.hasGitHubIssue ?? false)
        : CreateTaskGitHubOption.resolveCreateGitHubIssue(
            userWantsGitHubIssue: _createGitHubIssue,
            hasLinkedRepo: _hasLinkedRepo,
            githubAppReady: appReady,
          );
    if (createGitHubIssue && (owner.isEmpty || repo.isEmpty)) {
      showAppError(
        context,
        null,
        message:
            'This team has no linked GitHub repository. Re-link the repo and try again.',
      );
      return;
    }
    final assignees = _selectedAssignees
        .map((m) => m.githubUsername)
        .where((u) => u.isNotEmpty)
        .toList();
    final key = teamTasksKey(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
    );

    final milestonesState = context.read<WatchMilestonesBloc>().state;
    final milestones = milestonesState is WatchMilestonesLoaded
        ? milestonesState.milestones
        : const <MilestoneEntity>[];
    String? selectedTitle;
    if (_selectedMilestoneId != null) {
      for (final m in milestones) {
        if (m.id == _selectedMilestoneId) {
          selectedTitle = m.title;
          break;
        }
      }
      selectedTitle ??= widget.task?.milestone;
    }

    final auth = context.read<AuthBloc>().state;
    final actorLogin = auth is AuthenticatedState
        ? auth.user.githubUsername
        : null;
    final actorUid = auth is AuthenticatedState ? auth.user.id : null;
    final actorDisplayName = auth is AuthenticatedState
        ? (auth.user.displayName.isNotEmpty
              ? auth.user.displayName
              : auth.user.githubUsername)
        : null;
    final actorAvatarUrl = auth is AuthenticatedState
        ? auth.user.avatarUrl
        : null;
    // Stakeholder portal contract: store ISO-8601 (historical format).
    final dueDateIso = _selectedDueDate?.toIso8601String();

    final bool success;
    if (widget.isEditing) {
      final hadDueDate = widget.task?.dueDate != null;
      final params = UpdateIssueParams(
        issueId: widget.task!.id,
        owner: owner,
        repo: repo,
        workspaceId: team.workspaceId,
        teamId: team.id.toString(),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        assignees: assignees,
        milestone: selectedTitle,
        milestoneId: _selectedMilestoneId,
        clearMilestone:
            _selectedMilestoneId == null &&
            (widget.task?.milestoneId?.isNotEmpty ?? false),
        priority: _selectedPriority.name,
        dueDate: dueDateIso,
        clearDueDate: _selectedDueDate == null && hadDueDate,
        actorLogin: actorLogin,
        actorUid: actorUid,
      );
      success = await ref.read(tasksProvider(key).notifier).updateTask(params);
    } else {
      final params = CreateIssueParams(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        workspaceId: team.workspaceId,
        teamId: team.id.toString(),
        owner: owner,
        repo: repo,
        assignees: assignees,
        milestone: selectedTitle,
        milestoneId: _selectedMilestoneId,
        priority: _selectedPriority.name,
        dueDate: dueDateIso,
        actorLogin: actorLogin,
        actorUid: actorUid,
        actorDisplayName: actorDisplayName,
        actorAvatarUrl: actorAvatarUrl,
        createGitHubIssue: createGitHubIssue,
      );
      success = await ref.read(tasksProvider(key).notifier).createTask(params);
    }

    if (!mounted) return;

    if (success) {
      showAppSuccessOnHost(
        context,
        widget.isEditing
            ? 'Task updated successfully'
            : 'Task created successfully',
      );
      Navigator.of(context).pop(true);
    } else {
      final error = ref.read(tasksProvider(key)).error;
      showAppError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchMembersBloc, WatchMembersState>(
      listener: (context, state) {
        if (state is MembersLoaded && widget.isEditing) {
          _syncAssigneesFromMembers(
            TaskPermissions.members(context, widget.team.workspaceId),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: AppSpacing.lg),
          _buildTitleField(),
          const SizedBox(height: AppSpacing.md),
          _buildDescriptionField(),
          const SizedBox(height: AppSpacing.md),
          _buildAssigneeSection(),
          const SizedBox(height: AppSpacing.md),
          _buildPrioritySection(),
          const SizedBox(height: AppSpacing.md),
          _buildMilestoneField(),
          const SizedBox(height: AppSpacing.md),
          _buildDueDateField(),
          if (!widget.isEditing) ...[
            const SizedBox(height: AppSpacing.md),
            _buildGitHubIssueOption(),
          ],
          const SizedBox(height: AppSpacing.xl),
          _buildCreateButton(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.isEditing ? 'Edit Task' : 'Create Task',
              style: AppTextStyles.heading.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.close_rounded,
                color: AppColors.mutedOf(context),
              ),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.xs),
        Text(
          widget.isEditing
              ? 'Update this task in the workspace.'
              : 'Create a task for the team. GitHub issues are optional.',
          style: AppTextStyles.body.copyWith(
            color: AppColors.mutedOf(context),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildRequiredLabel(String label) {
    return RichText(
      text: TextSpan(
        text: label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.headingOf(context),
        ),
        children: [
          TextSpan(
            text: ' *',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.accentOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return Column(
      key: _titleFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequiredLabel('Task Title'),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _titleController,
          focusNode: _titleFocus,
          onChanged: (_) => setState(() {
            _titleError = CreateTaskFormRules.titleValidationMessage(
              _titleController.text,
            );
          }),
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.headingOf(context),
          ),
          decoration: InputDecoration(
            errorText: _titleError,
            errorMaxLines: 2,
            hintText: 'e.g. Implement login screen',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.mutedOf(context),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            filled: true,
            fillColor: AppColors.pageOf(context),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(
                color: AppColors.accentOf(context),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.errorOf(context)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(
                color: AppColors.errorOf(context),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Description (Optional)',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _descriptionController,
          maxLines: 4,
          maxLength: 500,
          onChanged: (_) => setState(() {}),
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.headingOf(context),
          ),
          decoration: InputDecoration(
            hintText: 'Add more context, requirements, or details...',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.mutedOf(context),
            ),
            contentPadding: const EdgeInsets.all(AppSpacing.md),
            filled: true,
            fillColor: AppColors.pageOf(context),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(
                color: AppColors.accentOf(context),
                width: 1.5,
              ),
            ),
            counterStyle: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssigneeSection() {
    return Column(
      key: _assigneesFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequiredLabel('Assignees'),
        const SizedBox(height: AppSpacing.sm),
        BlocBuilder<WatchMembersBloc, WatchMembersState>(
          builder: (context, state) {
            if (state is MembersLoadingState) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accentOf(context),
                    ),
                  ),
                ),
              );
            }

            if (state is WatchMembersFailure) {
              return Text(
                failureMessage(
                  state.message,
                  fallback: 'Could not load members. Please try again.',
                ),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.errorOf(context),
                ),
              );
            }

            final members = TaskPermissions.members(
              context,
              widget.team.workspaceId,
            );

            if (members.isEmpty) {
              return Text(
                'No workspace members yet.',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_assigneeError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      _assigneeError!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.errorOf(context),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: members.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final member = members[index];
                      final isSelected = _selectedAssignees.any(
                        (m) =>
                            m.uid == member.uid ||
                            m.githubUsername.toLowerCase() ==
                                member.githubUsername.toLowerCase(),
                      );
                      return _AssigneeAvatarTile(
                        member: member,
                        isSelected: isSelected,
                        onTap: () => _toggleAssignee(member),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPrioritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequiredLabel('Priority'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: TaskPriority.values.map((priority) {
            final isSelected = _selectedPriority == priority;
            final style = TaskPriorityStyles.of(context, priority);
            final icon = TaskPriorityStyles.iconFor(priority);
            return InkWell(
              onTap: () => setState(() => _selectedPriority = priority),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.pageOf(context)
                      : style.background,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: isSelected
                        ? style.accent
                        : AppColors.borderOf(context),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: style.accent),
                    SizedBox(width: AppSpacing.xs),
                    Text(
                      style.label,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? AppColors.headingOf(context)
                            : style.accent,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMilestoneField() {
    return BlocBuilder<WatchMilestonesBloc, WatchMilestonesState>(
      builder: (context, milestonesState) {
        final all = milestonesState is WatchMilestonesLoaded
            ? milestonesState.milestones
            : const <MilestoneEntity>[];
        final open = milestonesState is WatchMilestonesLoaded
            ? milestonesState.openMilestones
            : const <MilestoneEntity>[];
        final items = [
          ...open,
          if (_selectedMilestoneId != null &&
              !open.any((m) => m.id == _selectedMilestoneId))
            ...all.where((m) => m.id == _selectedMilestoneId),
        ];
        final isLoading =
            milestonesState is WatchMilestonesLoading ||
            milestonesState is WatchMilestonesInitial;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Milestone',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _selectedMilestoneId == null
                  ? ''
                  : (items.any((m) => m.id == _selectedMilestoneId)
                        ? _selectedMilestoneId
                        : ''),
              isExpanded: true,
              dropdownColor: AppColors.cardOf(context),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.headingOf(context),
              ),
              hint: Text(
                isLoading
                    ? 'Loading milestones…'
                    : items.isEmpty
                    ? 'No open milestones'
                    : 'Select milestone (optional)',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.mutedOf(context),
                ),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.mutedOf(context),
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                filled: true,
                fillColor: AppColors.cardOf(context),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.mdBorderRadius,
                  borderSide: BorderSide(color: AppColors.borderOf(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.mdBorderRadius,
                  borderSide: BorderSide(
                    color: AppColors.accentOf(context),
                    width: 1.5,
                  ),
                ),
              ),
              items: [
                DropdownMenuItem<String>(
                  value: '',
                  child: Text(
                    'None',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ),
                ...items.map(
                  (milestone) => DropdownMenuItem<String>(
                    value: milestone.id,
                    child: Text(
                      milestone.title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.headingOf(context),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedMilestoneId = (value == null || value.isEmpty)
                      ? null
                      : value;
                });
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _selectedDueDate ?? now;
    final last = DateTime(now.year + 5);
    // The picker rejects an initial date outside its range, such as an
    // overdue task's due date.
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      currentDate: now,
      firstDate: initial.isBefore(now) ? initial : now,
      lastDate: initial.isAfter(last) ? initial : last,
    );
    if (picked == null) return;
    setState(() => _selectedDueDate = picked);
  }

  Widget _buildDueDateField() {
    final label = _selectedDueDate == null
        ? 'No due date'
        : DateFormat.yMMMd().format(_selectedDueDate!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Due Date (Optional)',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        if (_selectedDueDate != null &&
            CreateTaskFormRules.isDueDateBeforeToday(_selectedDueDate!))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              'This due date is in the past. Save only if you still want it.',
              style: AppTextStyles.caption.copyWith(color: AppColors.warningOf(context)),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDueDate,
                icon: Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.headingOf(context),
                  side: BorderSide(color: AppColors.borderOf(context)),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  alignment: Alignment.centerLeft,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
            if (_selectedDueDate != null) ...[
              SizedBox(width: 8),
              IconButton(
                onPressed: () => setState(() => _selectedDueDate = null),
                icon: Icon(Icons.clear, color: AppColors.mutedOf(context)),
                tooltip: 'Clear due date',
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildGitHubIssueOption() {
    final appReady = _isGitHubAppReady(watch: true);
    final canOffer = CreateTaskGitHubOption.canOffer(
      hasLinkedRepo: _hasLinkedRepo,
      githubAppReady: appReady,
    );
    return CheckboxListTile(
      key: Key('create-github-issue-option'),
      value: canOffer && _createGitHubIssue,
      onChanged: canOffer
          ? (value) => setState(() => _createGitHubIssue = value ?? false)
          : null,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        'Create a GitHub issue',
        style: AppTextStyles.bodyMedium.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.headingOf(context),
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            CreateTaskGitHubOption.subtitle(
              hasLinkedRepo: _hasLinkedRepo,
              githubAppReady: appReady,
            ),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
          ),
          if (!canOffer)
            TextButton.icon(
              key: Key('create-github-issue-open-app'),
              onPressed: () =>
                  context.openGitHubAppSettings(widget.team.workspaceId),
              icon: Icon(Icons.hub_outlined, color: AppColors.accentOf(context)),
              label: Text(
                'Open GitHub App',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.accentOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCreateButton() {
    final key = teamTasksKey(
      workspaceId: widget.team.workspaceId,
      teamId: widget.team.id.toString(),
    );
    final isSubmitting = ref.watch(tasksProvider(key)).isSubmitting;
    final idleLabel = widget.isEditing ? 'Save Changes' : 'Create Task';
    final busyLabel = widget.isEditing ? 'Saving...' : 'Creating...';

    return SizedBox(
      width: double.infinity,
      height: AppHeights.buttonHeight,
      child: ElevatedButton.icon(
        onPressed: isSubmitting ? null : _onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryFillOf(context),
          foregroundColor: AppColors.onPrimaryFillOf(context),
          disabledBackgroundColor: AppColors.primaryFillOf(context).withValues(alpha: 0.4),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.primaryBorderRadius,
          ),
        ),
        icon: isSubmitting
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimaryFillOf(context),
                ),
              )
            : Icon(
                widget.isEditing ? Icons.save_rounded : Icons.send_rounded,
                size: 18,
              ),
        label: Text(
          isSubmitting ? busyLabel : idleLabel,
          style: AppTextStyles.button.copyWith(
            color: AppColors.onPrimaryFillOf(context),
          ),
        ),
      ),
    );
  }
}

class _AssigneeAvatarTile extends StatelessWidget {
  final MemberEntity member;
  final bool isSelected;
  final VoidCallback onTap;

  const _AssigneeAvatarTile({
    required this.member,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = member.memberName.isNotEmpty
        ? member.memberName
        : member.githubUsername;
    final firstName = displayName.split(RegExp(r'\s+')).first;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        width: 76,
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accentSoftOf(context)
              : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected
                ? AppColors.accentOf(context)
                : AppColors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.pageOf(context),
                  backgroundImage: member.memberAvatarUrl.isNotEmpty
                      ? NetworkImage(member.memberAvatarUrl)
                      : null,
                  child: member.memberAvatarUrl.isEmpty
                      ? Text(
                          firstName.isNotEmpty
                              ? firstName[0].toUpperCase()
                              : '?',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentOf(context),
                          ),
                        )
                      : null,
                ),
                if (isSelected)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.accentOf(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.headingOf(context),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
