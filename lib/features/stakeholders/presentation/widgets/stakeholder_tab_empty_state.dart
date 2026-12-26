import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:material_ui/material_ui.dart';

class StakeholderTabEmptyState extends StatelessWidget {
  final StakeholderStatus status;
  final VoidCallback? onInvite;

  const StakeholderTabEmptyState({
    super.key,
    required this.status,
    this.onInvite,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final padding = EdgeInsets.symmetric(
          horizontal: wide ? AppSpacing.xl : AppSpacing.md,
          vertical: AppSpacing.lg,
        );
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _icon,
                    size: wide ? 56 : 44,
                    color: AppColors.mutedTextColor,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.title.copyWith(
                      fontSize: wide ? 20 : 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _body,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.mutedTextColor,
                      height: 1.45,
                    ),
                  ),
                  if (status == StakeholderStatus.pending &&
                      onInvite != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: onInvite,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Invite by email'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData get _icon {
    switch (status) {
      case StakeholderStatus.pending:
        return Icons.hourglass_top_rounded;
      case StakeholderStatus.accepted:
        return Icons.verified_user_outlined;
      case StakeholderStatus.rejected:
        return Icons.block_outlined;
    }
  }

  String get _title {
    switch (status) {
      case StakeholderStatus.pending:
        return 'No pending invitations';
      case StakeholderStatus.accepted:
        return 'No active stakeholders yet';
      case StakeholderStatus.rejected:
        return 'No declined invitations';
    }
  }

  String get _body {
    switch (status) {
      case StakeholderStatus.pending:
        return 'Stakeholders receive a read-only project report by email. '
            'Invite clients, sponsors, or reviewers who are not workspace members.';
      case StakeholderStatus.accepted:
        return 'When someone accepts an invite, they appear here with access '
            'to the stakeholder portal for this workspace.';
      case StakeholderStatus.rejected:
        return 'If someone declines, you can send a fresh invitation from this tab.';
    }
  }
}
