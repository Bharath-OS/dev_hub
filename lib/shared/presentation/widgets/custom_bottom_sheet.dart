import 'package:dev_hub/shared/presentation/widgets/host_scaffold_messenger.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class CustomBottomSheet extends StatelessWidget {
  final Widget child;

  const CustomBottomSheet({super.key, required this.child});

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    bool isScrollControlled = true,
  }) {
    // Capture the host messenger *before* the sheet mounts its own
    // ScaffoldMessenger, so success feedback can outlive the sheet.
    final hostMessenger = ScaffoldMessenger.of(context);
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) => HostScaffoldMessenger(
        messenger: hostMessenger,
        child: CustomBottomSheet(child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final safeBottom = media.padding.bottom;
    // Isolated ScaffoldMessenger + Scaffold so *error* snackbars from sheet
    // children appear on the sheet (not behind it on the host messenger).
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: AppColors.cardOf(context),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppRadius.lg),
              topRight: Radius.circular(AppRadius.lg),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.md,
                top: AppSpacing.md,
                // Keyboard + home-indicator / gesture inset so trailing controls
                // (e.g. invite checkbox) are not clipped on phones.
                bottom: bottomInset + safeBottom + AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.zero,
                        child: child,
                      ),
                    ),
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
