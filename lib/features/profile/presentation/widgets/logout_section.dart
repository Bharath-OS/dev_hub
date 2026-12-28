import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class LogoutSection extends StatelessWidget {
  const LogoutSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('profile-entry-sign-out'),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: ProfileTileItem(
        icon: Icons.logout_rounded,
        iconColor: AppColors.onErrorContainerOf(context),
        iconBackgroundColor: AppColors.errorContainerOf(context),
        title: 'Sign out',
        titleColor: AppColors.errorOf(context),
        subtitle: 'Sign out of DevHub on this device',
        onTap: () async {
          final bool? shouldLogOut = await showAlertDialog(
            context: context,
            title: 'Sign out?',
            description: 'Do you want to sign out of DevHub?',
          );
          if (context.mounted && shouldLogOut == true) {
            context.read<AuthBloc>().add(AuthLogOut());
          }
        },
      ),
    );
  }
}
