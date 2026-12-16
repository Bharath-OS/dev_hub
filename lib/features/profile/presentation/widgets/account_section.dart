import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/edit_username_bottom_sheet_content.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              ProfileTileItem(
                icon: Icons.person_outline,
                title: 'Display Name',
                subtitle: 'Edit the name shown in DevHub',
                onTap: () {
                  final authState = context.read<AuthBloc>().state;
                  final currentUsername = authState is AuthenticatedState
                      ? authState.user.displayName
                      : '';
                  CustomBottomSheet.show<String>(
                    context: context,
                    child: EditUsernameBottomSheetContent(
                      currentUsername: currentUsername,
                    ),
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.border),
              BlocSelector<AuthBloc, AuthState, String>(
                selector: (state) {
                  return state is AuthenticatedState
                      ? '@${state.user.githubUsername}'
                      : '@guest';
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
              const Divider(height: 1, color: AppColors.border),
              BlocSelector<AuthBloc, AuthState, String>(
                selector: (state) {
                  if (state is AuthenticatedState) {
                    final email = state.user.email.trim();
                    return email.isEmpty ? 'No email from GitHub' : email;
                  }
                  return 'guest@gmail.com';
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
