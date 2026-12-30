import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Task card shared by the workspace Tasks tab, My Tasks and team tasks.
class TaskListTile extends StatelessWidget {
  final TasksEntity task;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final ValueChanged<TaskStatus>? onTransition;
  final VoidCallback? onDelete;
  final bool canEditOrComplete;
  final bool canDelete;
  final String? workspaceLabel;
  final String? teamLabel;

  /// Shows the workflow status above the title. The Overdue badge is always
  /// shown for overdue tasks.
  final bool showStatus;

  const TaskListTile({
    super.key,
    required this.task,
    required this.onTap,
    this.onEdit,
    this.onTransition,
    this.onDelete,
    this.canEditOrComplete = false,
    this.canDelete = false,
    this.workspaceLabel,
    this.teamLabel,
    this.showStatus = true,
  });

  @override
  Widget build(BuildContext context) {
    final overdue = task.isOverdue;
    final surface = overdue
        ? AppColors.taskOverdueSurfaceOf(context)
        : AppColors.cardOf(context);
    final border = overdue
        ? AppColors.taskOverdueBorderOf(context)
        : AppColors.taskCardBorderOf(context);
    final bar = overdue
        ? AppColors.taskOverdueBar
        : TaskPriorityStyles.barColor(task.priority);
    final description = task.description.trim().replaceAll(RegExp(r'\s+'), ' ');
    final contextLabel = [
      workspaceLabel,
      teamLabel,
    ].whereType<String>().where((label) => label.trim().isNotEmpty).join(' · ');
    final showMenu = canEditOrComplete || canDelete;
    final hasBadges = overdue || showStatus;

    final title = Text(
      task.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.bodyMedium.copyWith(
        fontSize: 15,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: AppColors.headingOf(context),
      ),
    );

    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PriorityPill(priority: task.priority),
        if (showMenu) _buildMenu(context),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdBorderRadius,
        boxShadow: const [
          BoxShadow(
            color: AppColors.taskCardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdBorderRadius,
          side: BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 5,
                child: ColoredBox(color: bar),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18, 10, showMenu ? 6 : 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: hasBadges
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: hasBadges
                              ? Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (overdue) const _OverdueBadge(),
                                    if (showStatus)
                                      _StatusBadge(status: task.status),
                                  ],
                                )
                              : Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: title,
                                ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        trailing,
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: showMenu ? 6 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasBadges) ...[const SizedBox(height: 6), title],
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w400,
                                color: AppColors.mutedOf(context),
                              ),
                            ),
                          ],
                          if (contextLabel.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            _MetaItem(
                              icon: Icons.groups_outlined,
                              label: contextLabel,
                              color: AppColors.mutedOf(context),
                            ),
                          ],
                          const SizedBox(height: 10),
                          _buildFooter(context, surface, overdue),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, Color surface, bool overdue) {
    final pr = task.linkedPr;
    final showPr = pr != null || task.hasGitHubIssue;
    final due = task.dueDate;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Caps only matter on very narrow screens or with large text.
        Widget capped(double fraction, Widget child) => ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth * fraction,
          ),
          child: child,
        );

        return Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: _Assignees(assignees: task.assignees, ring: surface),
                  ),
                  if (showPr) ...[
                    Container(
                      width: 1,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: AppColors.mutedOf(context).withValues(alpha: 0.4),
                    ),
                    capped(
                      0.3,
                      pr != null
                          ? _PrPill(number: pr.number)
                          : _MetaItem(
                              icon: Icons.link_off_rounded,
                              label: 'No PR',
                              color: AppColors.mutedOf(context),
                            ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            capped(
              0.45,
              _MetaItem(
                icon: Icons.calendar_today_outlined,
                label: due == null
                    ? 'No due date'
                    : DateFormat('MMM d, yyyy').format(due),
                color: overdue
                    ? AppColors.taskOverdueOf(context)
                    : AppColors.mutedOf(context),
                weight: overdue ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMenu(BuildContext context) {
    final primary = TaskStatusWorkflow.primaryTransition(task.status);
    final targets = canEditOrComplete && onTransition != null
        ? [
            ?primary,
            ...TaskStatusWorkflow.availableTransitions(
              task.status,
            ).where((target) => target != primary),
          ]
        : const <TaskStatus>[];

    PopupMenuItem<String> item(String value, String label, {Color? color}) {
      return PopupMenuItem(
        value: value,
        child: Text(
          label,
          style: AppTextStyles.bodyCompactMedium.copyWith(
            color: color ?? AppColors.headingOf(context),
          ),
        ),
      );
    }

    return SizedBox(
      width: 32,
      height: 32,
      child: PopupMenuButton<String>(
        tooltip: 'Task actions',
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_vert,
          size: 20,
          color: AppColors.mutedOf(context),
        ),
        onSelected: (value) {
          if (value == 'edit') {
            onEdit?.call();
          } else if (value.startsWith('status:')) {
            onTransition?.call(
              TaskStatus.values.byName(value.substring('status:'.length)),
            );
          } else if (value == 'delete') {
            onDelete?.call();
          }
        },
        itemBuilder: (context) => [
          if (canEditOrComplete) item('edit', 'Edit'),
          for (final target in targets)
            item(
              'status:${target.name}',
              TaskStatusWorkflow.actionLabel(task.status, target),
            ),
          if (canDelete)
            item('delete', 'Delete', color: AppColors.errorOf(context)),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color foreground;
  final Color background;
  final EdgeInsets padding;

  const _Pill({
    this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.fullBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.captionSmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  final TaskPriority priority;

  const _PriorityPill({required this.priority});

  @override
  Widget build(BuildContext context) {
    final style = TaskPriorityStyles.of(context, priority);
    return _Pill(
      icon: Icons.outlined_flag,
      label: style.label,
      foreground: style.accent,
      background: style.background,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    );
  }
}

class _OverdueBadge extends StatelessWidget {
  const _OverdueBadge();

  @override
  Widget build(BuildContext context) {
    return _Pill(
      icon: Icons.schedule_rounded,
      label: 'Overdue',
      foreground: AppColors.taskOverdueOf(context),
      background: AppColors.taskOverdueContainerOf(context),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final TaskStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      TaskStatus.created => (
        AppColors.mutedOf(context),
        AppColors.quickActionGrayOf(context),
      ),
      TaskStatus.started => (
        AppColors.infoOf(context),
        AppColors.infoContainerOf(context),
      ),
      TaskStatus.inProgress => (
        AppColors.accentOf(context),
        AppColors.primaryFixedOf(context),
      ),
      TaskStatus.completed || TaskStatus.closed => (
        AppColors.successOf(context),
        AppColors.successContainerOf(context),
      ),
    };
    return _Pill(
      label: TaskStatusWorkflow.label(status),
      foreground: foreground,
      background: background,
    );
  }
}

class _PrPill extends StatelessWidget {
  final int number;

  const _PrPill({required this.number});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pull request $number',
      excludeSemantics: true,
      child: _Pill(
        icon: Icons.call_merge_rounded,
        label: '#$number',
        foreground: AppColors.accentOf(context),
        background: AppColors.pillOf(context),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final FontWeight weight;

  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
    this.weight = FontWeight.w500,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.captionSmall.copyWith(
              fontSize: 12,
              fontWeight: weight,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _Assignees extends StatelessWidget {
  static const double _size = 24;
  static const double _step = 20;
  static const int _maxVisible = 2;

  final List<MemberEntity> assignees;
  final Color ring;

  const _Assignees({required this.assignees, required this.ring});

  @override
  Widget build(BuildContext context) {
    if (assignees.isEmpty) {
      return _MetaItem(
        icon: Icons.person_outline,
        label: 'Unassigned',
        color: AppColors.mutedOf(context),
      );
    }

    final names = assignees.map(_nameOf).join(', ');
    final visible = assignees.take(_maxVisible).toList();
    final extra = assignees.length - visible.length;
    final circles = <Widget>[
      for (final member in visible) _Avatar(member: member, ring: ring),
      if (extra > 0)
        _Circle(
          ring: ring,
          color: AppColors.primaryFixedOf(context),
          child: Text(
            '+$extra',
            style: AppTextStyles.captionSmall.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.accentOf(context),
            ),
          ),
        ),
    ];

    final stack = SizedBox(
      width: _size + _step * (circles.length - 1),
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < circles.length; i++)
            Positioned(left: _step * i, child: circles[i]),
        ],
      ),
    );

    return Tooltip(
      message: names,
      excludeFromSemantics: true,
      child: Semantics(
        label: 'Assigned to $names',
        excludeSemantics: true,
        child: assignees.length == 1
            ? LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 64) {
                    return FittedBox(fit: BoxFit.scaleDown, child: stack);
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      stack,
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          names,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.captionSmall.copyWith(
                            fontSize: 12,
                            color: AppColors.mutedOf(context),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: stack,
              ),
      ),
    );
  }
}

String _nameOf(MemberEntity member) => member.memberName.trim().isNotEmpty
    ? member.memberName.trim()
    : member.githubUsername.trim();

class _Avatar extends StatelessWidget {
  static final _githubLogin = RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$');

  final MemberEntity member;
  final Color ring;

  const _Avatar({required this.member, required this.ring});

  /// Tasks store only GitHub logins, so fall back to the public avatar.
  String? get _url {
    final stored = member.memberAvatarUrl.trim();
    if (stored.isNotEmpty) return stored;
    final login = member.githubUsername.trim();
    if (!_githubLogin.hasMatch(login)) return null;
    return 'https://github.com/$login.png?size=64';
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameOf(member);
    final fill = AppColors.teamAvatarFill(name, opacity: 1);
    final initial = Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: AppTextStyles.captionSmall.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.contrastingOn(fill),
      ),
    );
    final url = _url;
    return _Circle(
      ring: ring,
      color: fill,
      child: url == null
          ? initial
          : Image.network(
              url,
              width: _Assignees._size,
              height: _Assignees._size,
              fit: BoxFit.cover,
              cacheWidth: 64,
              frameBuilder: (_, child, frame, sync) =>
                  sync || frame != null ? child : Center(child: initial),
              errorBuilder: (_, _, _) => Center(child: initial),
            ),
    );
  }
}

class _Circle extends StatelessWidget {
  final Color ring;
  final Color color;
  final Widget child;

  const _Circle({required this.ring, required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _Assignees._size,
      height: _Assignees._size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
      padding: const EdgeInsets.all(1.5),
      child: ClipOval(
        child: ColoredBox(
          color: color,
          child: Center(child: child),
        ),
      ),
    );
  }
}
