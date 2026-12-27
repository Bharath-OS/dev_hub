import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/shared/presentation/widgets/snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Content for [CustomBottomSheet] — create or edit a workspace milestone.
class CreateEditMilestoneSheet extends ConsumerStatefulWidget {
  final String workspaceId;
  final String owner;
  final String repo;
  final String createdBy;
  final MilestoneEntity? milestone;

  const CreateEditMilestoneSheet({
    super.key,
    required this.workspaceId,
    required this.owner,
    required this.repo,
    required this.createdBy,
    this.milestone,
  });

  bool get isEditing => milestone != null;

  @override
  ConsumerState<CreateEditMilestoneSheet> createState() =>
      _CreateEditMilestoneSheetState();
}

class _CreateEditMilestoneSheetState
    extends ConsumerState<CreateEditMilestoneSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _dueDate;
  bool _markClosed = false;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final existing = widget.milestone;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _dueDate = existing.dueDate;
      _markClosed = existing.isClosed;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime.now(),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: AppColors.primaryContainer),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _onSubmit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Title is required');
      return;
    }
    setState(() => _titleError = null);

    final notifier = ref.read(milestonesProvider(widget.workspaceId).notifier);
    final bool success;

    if (widget.isEditing) {
      final existing = widget.milestone!;
      success = await notifier.update(
        UpdateMilestoneParams(
          workspaceId: widget.workspaceId,
          milestoneId: existing.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dueDate: _dueDate,
          clearDueDate: _dueDate == null && existing.dueDate != null,
          state: _markClosed ? 'closed' : 'open',
        ),
      );
    } else {
      success = await notifier.create(
        CreateMilestoneParams(
          workspaceId: widget.workspaceId,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dueDate: _dueDate,
          owner: widget.owner,
          repo: widget.repo,
          createdBy: widget.createdBy,
        ),
      );
    }

    if (!mounted) return;

    if (success) {
      CustomSnackBar.show(
        context: context,
        message: widget.isEditing ? 'Milestone updated' : 'Milestone created',
        color: AppColors.success,
      );
      Navigator.of(context).pop(true);
    } else {
      final error =
          ref.read(milestonesProvider(widget.workspaceId)).error ??
          (widget.isEditing
              ? 'Failed to update milestone'
              : 'Failed to create milestone');
      CustomSnackBar.show(
        context: context,
        message: error,
        color: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref
        .watch(milestonesProvider(widget.workspaceId))
        .isSubmitting;

    // Keyboard/safe-area bottom inset is applied by [CustomBottomSheet].
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.sm,
        right: AppSpacing.sm,
        top: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.isEditing ? 'Edit milestone' : 'New milestone',
            style: AppTextStyles.heading.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.headingTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Track a release or sprint for this workspace repo.',
            style: AppTextStyles.body.copyWith(
              color: AppColors.mutedTextColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Title',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {
              _titleError = _titleController.text.trim().isEmpty
                  ? 'Title is required'
                  : null;
            }),
            decoration: _inputDecoration(
              'e.g. MVP Launch',
            ).copyWith(errorText: _titleError),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Description',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: _inputDecoration('Optional overview'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Due date',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: _pickDueDate,
            borderRadius: AppRadius.mdBorderRadius,
            child: InputDecorator(
              decoration: _inputDecoration('Choose a date'),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _dueDate == null
                          ? 'No due date'
                          : DateFormat.yMMMMd().format(_dueDate!),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _dueDate == null
                            ? AppColors.outline
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(
                        Icons.clear,
                        size: 18,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (widget.isEditing) ...[
            const SizedBox(height: AppSpacing.md),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Mark as closed',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              value: _markClosed,
              activeThumbColor: AppColors.primaryContainer,
              onChanged: (value) => setState(() => _markClosed = value),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: isSubmitting ? null : _onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                disabledBackgroundColor: AppColors.outlineVariant,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.mdBorderRadius,
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Text(
                      widget.isEditing ? 'Save changes' : 'Create milestone',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.outline),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      filled: true,
      fillColor: AppColors.surfaceContainerLowest,
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdBorderRadius,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdBorderRadius,
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}
