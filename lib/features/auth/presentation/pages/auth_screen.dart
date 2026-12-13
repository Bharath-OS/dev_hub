import 'package:dev_hub/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../shared/presentation/widgets/app_logo_header.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/register_screen_widgets/app_logo.dart';
import '../widgets/register_screen_widgets/authentication_button.dart';
import '../widgets/register_screen_widgets/background_decoration.dart';
import '../widgets/register_screen_widgets/register_screen_texts.dart';
import 'choose_org_screen.dart';
import 'no_organization_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _bgAnimationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _bgAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _bgAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bgAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          String message = '';
          Color color = AppColors.success;
          if (state is AuthSuccess) {
            context.read<AuthBloc>().add(AuthOrgVerification(state.user));
            return;
          } else if (state is AuthOrgAdminSuccess) {
            message = 'Organization verified successfully!';
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthOrgSuccess) {
            message = 'Successfully retrieved all the organizations.';
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => ChooseOrgScreen(user: state.user),
              ),
              (route) => false,
            );
          } else if (state is AuthNoOrganization) {
            message =
                'Sorry, we couldn\'t find any organization in your account.';
            color = AppColors.error;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => NoOrganizationScreen(user: state.user),
              ),
              (route) => false,
            );
          } else if (state is AuthOrgMember) {
            message = 'Organization verified successfully!';
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthOrgError) {
            message = state.message;
            color = AppColors.error;
          } else if (state is AuthFailure) {
            message = state.message;
            color = AppColors.error;
          }
          if (message.isEmpty) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: color,
            ),
          );
        },
        child: Stack(
          children: [
            // Dynamic subtle animated background elements
            BackgroundDecoration(pulseAnimation: _pulseAnimation),

            // Main Content Area
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.marginMobile,
                    vertical: AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const AppLogoHeader(size: 84),
                      const SizedBox(height: AppSpacing.lg),

                      WelcomeText(),
                      const SizedBox(height: AppSpacing.sm),

                      DescriptionText(),
                      const SizedBox(height: AppSpacing.xl),

                      AppLogoContainer(),
                      const SizedBox(height: AppSpacing.xxl),

                      // Authentication Action Button
                      AuthenticationButton(),
                      const SizedBox(height: AppSpacing.lg),

                      const TermsAndPrivacyText(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
