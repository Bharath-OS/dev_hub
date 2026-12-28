import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/edit_username_bottom_sheet_content.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/auth/auth_session_user.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_text_styles.dart';

class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: Column(
            children: [
              ProfileTileItem(
                key: const ValueKey('profile-entry-edit-display-name'),
                icon: Icons.person_outline,
                title: 'Edit display name',
                subtitle: 'Change the name shown across DevHub',
                onTap: () {
                  final authState = context.read<AuthBloc>().state;
                  final currentUsername =
                      userFromAuthState(authState)?.displayName ?? '';
                  CustomBottomSheet.show<String>(
                    context: context,
                    child: EditUsernameBottomSheetContent(
                      currentUsername: currentUsername,
                    ),
                  );
                },
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              BlocSelector<AuthBloc, AuthState, String>(
                selector: (state) {
                  final user = userFromAuthState(state);
                  final handle = user?.githubUsername.trim() ?? '';
                  return handle.isEmpty
                      ? 'GitHub handle unavailable'
                      : '@$handle';
                },
                builder: (context, githubHandle) {
                  return ProfileTileItem(
                    icon: Icons.code_rounded,
                    title: 'GitHub Account',
                    subtitle: '$githubHandle · Managed by GitHub',
                    showChevron: false,
                  );
                },
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              BlocSelector<AuthBloc, AuthState, String>(
                selector: (state) {
                  final user = userFromAuthState(state);
                  if (user == null) return 'Sign in to view email';
                  final email = user.email.trim();
                  return email.isEmpty ? 'No email from GitHub' : email;
                },
                builder: (context, email) {
                  return ProfileTileItem(
                    icon: Icons.mail_outline,
                    title: 'Email',
                    subtitle: '$email · Linked via GitHub',
                    showChevron: false,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
