import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../shared/presentation/widgets/primary_button.dart';
import '../../domain/entities/user_entity.dart';
import '../bloc/auth_bloc.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';

class MemberOnlyScreen extends StatelessWidget {
  final UserEntity user;
  final GitHubOrgInfo? selectedOrg;

  const MemberOnlyScreen({
    super.key,
    required this.user,
    this.selectedOrg,
  });

  String get _activeOrgName {
    if (selectedOrg != null && selectedOrg!.login.isNotEmpty) {
      return selectedOrg!.login;
    }
    if (user.currentOrganizationLogin != null &&
        user.currentOrganizationLogin!.isNotEmpty) {
      return user.currentOrganizationLogin!;
    }
    return user.allOrganizations?.map((org) => org.login).join(', ') ?? '';
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out and choose a different GitHub account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AuthBloc>().add(AuthLogOut());
            },
            child: Text(
              'Sign Out',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.errorOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orgName = _activeOrgName;

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.pageOf(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
          tooltip: 'Back to Organizations',
          onPressed: () => context.goChooseOrg(user),
        ),
        title: Text(
          'Member Portal',
          style: AppTextStyles.title.copyWith(
            color: AppColors.headingOf(context),
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout_rounded, color: AppColors.mutedOf(context)),
            tooltip: 'Sign Out',
            onPressed: () => _confirmSignOut(context),
          ),
        ],
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthOrgAdminSuccess) {
            context.goChooseOrg(state.user);
          } else if (state is AuthNoOrganization) {
            context.goNoOrganization(state.user);
          } else if (state is AuthOrgMember) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Checked: No new workspace invitation found yet. Please ask an admin to add you to a team.',
                ),
                backgroundColor: AppColors.info,
              ),
            );
          } else if (state is AuthOrgError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          } else if (state is AuthLogoutSuccess) {
            context.goAuth();
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.marginMobile,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Badge container
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.softSurfaceOf(context),
                      ),
                      child: Icon(
                        Icons.badge_outlined,
                        size: 44,
                        color: AppColors.accentOf(context),
                      ),
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Title
                    Text(
                      'Member Access',
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.headingOf(context),
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppSpacing.sm),

                    // Organization Pill
                    if (orgName.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.pillOf(context),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.business_rounded,
                              size: 15,
                              color: AppColors.accentOf(context),
                            ),
                            SizedBox(width: 6),
                            Text(
                              orgName,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.accentOf(context),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppSpacing.md),
                    ],

                    // Description text
                    Text(
                      'You are connected to $orgName as a team member. '
                      'Workspaces and teams must be assigned to you by an organization administrator. '
                      'Once an admin invites you to a repository or workspace, tap "Check Invitations" below.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.mutedOf(context),
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    // Primary Action: Refresh / Check invitations
                    PrimaryButton(
                      text: 'Check Invitations',
                      onPressed: () {
                        context.read<AuthBloc>().add(AuthOrgVerification(user));
                      },
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: AppColors.onPrimaryFillOf(context),
                      ),
                    ),
                    SizedBox(height: AppSpacing.md),

                    // Secondary Action: Switch Organization
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppHeights.buttonHeight),
                        side: BorderSide(color: AppColors.borderOf(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                        ),
                      ),
                      onPressed: () => context.goChooseOrg(user),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.headingOf(context),
                        size: 20,
                      ),
                      label: Text(
                        'Switch Organization',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.headingOf(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
