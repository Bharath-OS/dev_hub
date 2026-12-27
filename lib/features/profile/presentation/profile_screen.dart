import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/account_section.dart';
import 'package:dev_hub/features/profile/presentation/widgets/current_organization_section.dart';
import 'package:dev_hub/features/profile/presentation/widgets/logout_section.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_footer_section.dart';
import 'package:dev_hub/features/profile/presentation/widgets/notification_preferences_section.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_header_section.dart';
import 'package:dev_hub/features/subscription/presentation/widgets/upgrade_to_pro_banner.dart';
import 'package:dev_hub/features/profile/presentation/widgets/subscription_section.dart';
import 'package:dev_hub/shared/presentation/widgets/drag_to_refresh.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/layout/main_shell_scroll_padding.dart';
import '../../auth/domain/entities/user_entity.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _onRefresh(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();
    final user = userFromAuthState(authBloc.state);
    if (user == null) return;

    authBloc.add(AuthOrgVerification(user));
    final next = await authBloc.stream.firstWhere(
      (next) =>
          next is AuthOrgAdminSuccess ||
          next is AuthOrgMember ||
          next is AuthOrgSuccess ||
          next is AuthOrgError ||
          next is AuthNoOrganization,
    );
    if (!context.mounted) return;
    if (next is AuthOrgError) {
      showAppError(context, next.message); // String → failureMessage mapping
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      body: MultiBlocListener(
        listeners: [
          BlocListener<AuthBloc, AuthState>(
            listener: (context, state) {
              if (state is AuthLogoutSuccess) {
                context.goAuth();
              } else if (state is AuthFailure) {
                showAppError(context, state.message);
              }
            },
          ),
          BlocListener<ProfileBloc, ProfileState>(
            listener: (context, state) {
              if (state is ProfilePictureUpdated) {
                context.read<AuthBloc>().add(
                  AuthLocalProfilePatched(avatarUrl: state.user.avatarUrl),
                );
                showAppSuccess(context, 'Profile picture updated.');
              } else if (state is ProfilePictureUpdateFailure) {
                showAppError(context, state.error);
              } else if (state is UsernameUpdated) {
                context.read<AuthBloc>().add(
                  AuthLocalProfilePatched(displayName: state.newUsername),
                );
                // Success snackbar is shown by EditUsernameBottomSheetContent
                // via showAppSuccessOnHost so it survives the sheet messenger.
              }
            },
          ),
        ],
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: DragToRefresh.scrollView(
                onRefresh: () => _onRefresh(context),
                padding: EdgeInsets.fromLTRB(
                  16,
                  20,
                  16,
                  20 + mainShellScrollBottomPadding(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ProfileHeaderSection(),
                    const SizedBox(height: 24),
                    BlocSelector<AuthBloc, AuthState, UserEntity?>(
                      selector: (state) {
                        if (state is AuthenticatedState) return state.user;
                        // Keep last org UI visible while refresh re-verifies.
                        if (state is AuthOrgVerifying) return state.user;
                        if (state is AuthOrgError) return state.user;
                        if (state is AuthNoOrganization) return state.user;
                        return null;
                      },
                      builder: (context, user) {
                        if (user == null) {
                          return const SizedBox.shrink();
                        }
                        return CurrentOrganizationSection(user: user);
                      },
                    ),
                    const SizedBox(height: 24),
                    const UpgradeToProBanner(),
                    const SizedBox(height: 24),
                    const AccountSection(),
                    const SizedBox(height: 24),
                    const NotificationPreferencesSection(),
                    const SizedBox(height: 24),
                    const SubscriptionSection(),
                    const SizedBox(height: 24),
                    const LogoutSection(),
                    const SizedBox(height: 24),
                    const ProfileFooterSection(),
                    const SizedBox(height: 16),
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
