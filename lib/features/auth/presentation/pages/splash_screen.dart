import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../bloc/auth_bloc.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  void _checkAuthAndNavigate() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    context.read<AuthBloc>().add(AuthCheckSession());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthSessionNotFound) {
            context.goAuth();
          } else if (state is AuthSessionRestored) {
            context.goHome();
          } else if (state is AuthSuccess) {
            context.read<AuthBloc>().add(AuthOrgVerification(state.user));
          } else if (state is AuthOrgAdminSuccess) {
            context.goHome();
          } else if (state is AuthNoOrganization) {
            context.goNoOrganization(state.user);
          } else if (state is AuthOrgSuccess) {
            context.goHome();
          } else if (state is AuthOrgMember) {
            context.goHome();
          } else if (state is AuthFailure || state is AuthOrgError) {
            context.goAuth();
          }
        },
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 150,
                child: Image.asset('assets/app_icon/app_logo.png'),
              ),
              SizedBox(
                width: 150,
                child: LinearProgressIndicator(
                  color: AppColors.white,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
