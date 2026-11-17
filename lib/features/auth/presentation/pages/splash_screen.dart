import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../bloc/auth_bloc.dart';
import 'auth_screen.dart';
import 'no_organization_screen.dart';
import '../../../../../main_screen.dart';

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
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AuthScreen()),
              (route) => false,
            );
          } else if (state is AuthSessionRestored) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthSuccess) {
            context.read<AuthBloc>().add(AuthOrgVerification(state.user));
          } else if (state is AuthOrgAdminSuccess) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthNoOrganization) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => NoOrganizationScreen(user: state.user),
              ),
              (route) => false,
            );
          } else if (state is AuthOrgSuccess) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthOrgMember) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainClass()),
              (route) => false,
            );
          } else if (state is AuthFailure || state is AuthOrgError) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AuthScreen()),
              (route) => false,
            );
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
