import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../bloc/auth_bloc.dart';
import '../splash_auth_navigation.dart';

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

  void _onAuthState(BuildContext context, AuthState state) {
    switch (splashAuthDestinationFor(state)) {
      case SplashAuthDestination.auth:
        context.goAuth();
      case SplashAuthDestination.home:
        context.goHome();
      case SplashAuthDestination.chooseOrg:
        if (state is AuthOrgSuccess) {
          context.goChooseOrg(state.user);
        }
      case SplashAuthDestination.noOrganization:
        if (state is AuthNoOrganization) {
          context.goNoOrganization(state.user);
        }
      case SplashAuthDestination.verifyOrg:
        if (state is AuthSuccess) {
          context.read<AuthBloc>().add(AuthOrgVerification(state.user));
        }
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.accentOf(context),
      body: BlocListener<AuthBloc, AuthState>(
        listener: _onAuthState,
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
                  color: AppColors.onPrimaryOf(context),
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
