import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_email.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_validation.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/stakeholder_mutation_errors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InviteStakeholdersSheet extends ConsumerStatefulWidget {
  final String workspaceId;
  final String workspaceName;
  final String invitedByUid;
  final String invitedByDisplayName;
  final String? inviterEmail;

  const InviteStakeholdersSheet({
    super.key,
    required this.workspaceId,
    required this.workspaceName,
    required this.invitedByUid,
    this.invitedByDisplayName = '',
    this.inviterEmail,
  });

  @override
  ConsumerState<InviteStakeholdersSheet> createState() =>
      _InviteStakeholdersSheetState();
}

class _InviteStakeholdersSheetState
    extends ConsumerState<InviteStakeholdersSheet> {
  final _inputController = TextEditingController();
  final _focusNode = FocusNode();
  final List<String> _emails = [];
  bool _submitting = false;
  String? _fieldError;

  @override
  void dispose() {
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clearFieldError() {
    if (_fieldError != null) {
      setState(() => _fieldError = null);
    }
  }

  void _setFieldError(String message) {
    setState(() => _fieldError = message);
  }

  void _commitInput() {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return;

    final tokens = StakeholderEmail.parseTokens(raw);
    final invalid = tokens.where((e) => !StakeholderEmail.isValid(e)).toList();
    if (invalid.isNotEmpty) {
      _setFieldError('Invalid email(s): ${invalid.join(', ')}');
      return;
    }

    final merged = StakeholderEmail.dedupeAndNormalize([..._emails, ...tokens]);

    setState(() {
      _fieldError = null;
      _emails
        ..clear()
        ..addAll(merged);
    });
    _inputController.clear();
  }

  void _removeEmail(String email) {
    setState(() {
      _emails.remove(email);
      _fieldError = null;
    });
  }

  Future<void> _sendInvites() async {
    _commitInput();
    if (_fieldError != null) return;

    if (_emails.isEmpty) {
      _setFieldError('Add at least one email');
      return;
    }

    setState(() => _submitting = true);
    try {
      final existing = ref
          .read(workspaceStakeholdersProvider(widget.workspaceId))
          .maybeWhen(
            data: (List<StakeholderEntity> data) => data,
            orElse: () => const <StakeholderEntity>[],
          );
      final useCase = ref.read(inviteStakeholdersUseCaseProvider);
      await useCase(
        workspaceId: widget.workspaceId,
        workspaceName: widget.workspaceName,
        invitedByUid: widget.invitedByUid,
        invitedByDisplayName: widget.invitedByDisplayName,
        emails: _emails,
        existingStakeholders: existing,
        inviterEmail: widget.inviterEmail,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on InvalidStakeholderEmailsException catch (e) {
      if (mounted) {
        _setFieldError('Invalid email(s): ${e.invalidEmails.join(', ')}');
      }
    } on StakeholderSelfInviteException catch (_) {
      if (mounted) {
        _setFieldError('You cannot invite your own email address.');
      }
    } on DuplicateStakeholderEmailsException catch (_) {
      if (mounted) {
        _setFieldError('Already invited');
      }
    } catch (e) {
      if (mounted) {
        _setFieldError(
          friendlyStakeholderMutationError(e, action: 'send invites'),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the stakeholders stream warm so send can read duplicates reliably.
    ref.watch(workspaceStakeholdersProvider(widget.workspaceId));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.lg,
          bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Invite stakeholders',
              style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'They receive a read-only project report link by email.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ..._emails.map(
                  (email) => InputChip(
                    key: Key('chip-$email'),
                    label: Text(email, style: AppTextStyles.caption),
                    onDeleted: () => _removeEmail(email),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _inputController,
              focusNode: _focusNode,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: 'email@company.com, another@co.com',
                hintStyle: AppTextStyles.caption.copyWith(
                  color: AppColors.mutedOf(context),
                ),
                isDense: true,
                border: const OutlineInputBorder(),
                errorText: _fieldError,
                errorMaxLines: 3,
              ),
              onChanged: (_) => _clearFieldError(),
              onSubmitted: (_) => _commitInput(),
              onEditingComplete: _commitInput,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _submitting ? null : _sendInvites,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send invites'),
            ),
          ],
        ),
      ),
    );
  }
}
