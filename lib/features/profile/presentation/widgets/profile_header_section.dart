import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../bloc/profile_bloc.dart';

class ProfileHeaderSection extends StatelessWidget {
  // final String avatarUrl , required this.avatarUrl;

  const ProfileHeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        return Column(
          children: [
            // Profile Image with Edit Button
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: NetworkImage(
                      state is AuthenticatedState ? state.user.avatarUrl!: '',
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        // TODO: Add backend logic to edit profile avatar
                        print('Clicked: Change Profile Avatar');
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit_sharp,
                          color: AppColors.onPrimary,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Name
            BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, profileState) {
                return Center(
                  child: state is AuthenticatedState
                      ? Text(
                      profileState is UsernameUpdated? profileState.newUsername: state.user.displayName, style: AppTextStyles.heading)
                      : Text('Guest', style: AppTextStyles.heading),
                );
              },
            ),
            const SizedBox(height: 4),
            // Handle
            Center(
              child: state is AuthenticatedState
                  ? Text(
                '@${state.user.githubUsername}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.outline,
                ),
              )
                  : Text(
                '@guest',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.outline,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Badges Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Badge 1: Workspace Admin
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        state is AuthenticatedState
                            ? (state.user.ownOrganizations?.isNotEmpty ?? false)
                            ? 'Workspace Admin'
                            : "Workspace Member"
                            : "Guest",
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Badge 2: Premium Plan
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.star,
                        size: 16,
                        color: AppColors.onSuccessContainer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Premium Plan',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.onSuccessContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
