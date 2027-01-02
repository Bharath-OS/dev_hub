import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/utils/format_date.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class ProfileFooterSection extends StatelessWidget {
  const ProfileFooterSection({super.key});

  @override
  Widget build(BuildContext context) {
    final user = userFromAuthState(context.watch<AuthBloc>().state);
    final String accountCreatedDate = user == null
        ? ""
        : FormatDate.formatDateByDayMonthYear(user.createdAt);
    return Center(
      child: Text(
        'Member since $accountCreatedDate',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
      ),
    );
  }
}
