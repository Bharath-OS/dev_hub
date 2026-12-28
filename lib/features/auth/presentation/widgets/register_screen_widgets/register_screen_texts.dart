import 'package:material_ui/material_ui.dart';

import '../../../../../../core/constants/app_colors.dart';
import '../../../../../../core/constants/app_text_styles.dart';

class DescriptionText extends StatelessWidget {
  const DescriptionText({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      'Manage GitHub projects, communicate with your team, and track development progress from one place.',
      style: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.mutedOf(context),
      ),
      textAlign: TextAlign.center,
    );
  }
}

class WelcomeText extends StatelessWidget {
  const WelcomeText({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      'Welcome to DevHub',
      style: AppTextStyles.heading.copyWith(
        color: AppColors.headingOf(context),
        fontWeight: FontWeight.w700,
      ),
      textAlign: TextAlign.center,
    );
  }
}

// Private terms & privacy text component.
class TermsAndPrivacyText extends StatelessWidget {
  const TermsAndPrivacyText({super.key});

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        text: 'By continuing you agree to our\n',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.mutedOf(context),
        ),
        children: [
          TextSpan(
            text: 'Terms and Privacy Policy.',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.accentOf(context),
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}

