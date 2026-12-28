import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../shared/presentation/widgets/primary_button.dart';
import '../../domain/entities/user_entity.dart';
import '../bloc/auth_bloc.dart';

class NoOrganizationScreen extends StatelessWidget {
  final UserEntity user;
  const NoOrganizationScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    String message = 'Something went wrong.';
    Color color = AppColors.errorOf(context);
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthOrgSuccess) {
            message = 'Successfully found an organization.';
            color = AppColors.successOf(context);
            context.goChooseOrg(state.user);
          } else if (state is AuthOrgAdminSuccess) {
            color = AppColors.successOf(context);
            message = 'Found an organization. Navigating to the main screen';
            context.goHome();
          } else if (state is AuthNoOrganization) {
            color = AppColors.errorOf(context);
            message = 'Couldn\'t find any organizations. Try again later.';
          } else if (state is AuthOrgMember) {
            message = 'Found an organization. Navigating you to the home screen';
            color = AppColors.successOf(context);
            context.goHome();
          } else if (state is AuthOrgError) {
            message = state.message;
            color = AppColors.errorOf(context);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: color),
          );
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.marginMobile,
                vertical: AppSpacing.lg,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.warningContainerOf(context),
                    ),
                    child: Icon(
                      Icons.group_off_rounded,
                      size: 48,
                      color: AppColors.warningOf(context),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  Text(
                    'No Organizations Found',
                    style: AppTextStyles.heading.copyWith(
                      color: AppColors.headingOf(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text(
                    'Your GitHub account (${user.githubUsername}) isn\'t a member of any organizations yet. '
                    'Ask an organization admin or team lead to invite you, then come back and check again.',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  PrimaryButton(
                    text: 'Refresh',
                    onPressed: () {
                      context.read<AuthBloc>().add(AuthOrgVerification(user));
                    },
                    icon: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: AppColors.onPrimaryFillOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
