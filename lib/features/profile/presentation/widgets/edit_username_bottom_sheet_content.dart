import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/profile/bloc/profile_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/display_name_validator.dart';

class EditUsernameBottomSheetContent extends StatefulWidget {
  final String currentUsername;

  const EditUsernameBottomSheetContent({
    super.key,
    required this.currentUsername,
  });

  @override
  State<EditUsernameBottomSheetContent> createState() =>
      _EditUsernameBottomSheetContentState();
}

class _EditUsernameBottomSheetContentState
    extends State<EditUsernameBottomSheetContent> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();
  String? _fieldError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentUsername);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) =>
      DisplayNameValidator.validate(value, widget.currentUsername);

  void _onSave() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });
      context.read<ProfileBloc>().add(
        EditUsernameEvent(_controller.text.trim()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is UsernameUpdated) {
          showAppSuccessOnHost(context, 'Display name updated');
          Navigator.of(context).pop(state.newUsername);
        } else if (state is ProfileFailure) {
          setState(() {
            _isSubmitting = false;
            // Never surface raw exception text in the form field.
            _fieldError = failureMessage(
              state.error,
              fallback: 'Could not update display name. Please try again.',
            );
          });
        }
      },
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Edit Display Name',
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4),
            Text(
              'This name is shown in DevHub. It does not change your GitHub username.',
              style: AppTextStyles.caption,
            ),
            SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _controller,
              style: AppTextStyles.body.copyWith(color: AppColors.headingOf(context)),
              decoration: InputDecoration(
                hintText: 'Enter display name',
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.mutedOf(context),
                ),
                errorText: _fieldError,
                filled: true,
                fillColor: AppColors.fieldOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.borderOf(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.borderOf(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppColors.accentOf(context),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              validator: (value) {
                if (_fieldError != null) {
                  _fieldError = null;
                }
                return _validate(value);
              },
            ),
            SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.mutedOf(context),
                      side: BorderSide(color: AppColors.borderOf(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: AppColors.onPrimaryFillOf(context),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimaryFillOf(context),
                            ),
                          )
                        : Text(
                            'Save',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.onPrimaryFillOf(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
