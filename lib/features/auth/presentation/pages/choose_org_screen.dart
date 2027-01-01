import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import '../../../../shared/presentation/widgets/primary_button.dart';
import '../../domain/entities/user_entity.dart';
import '../bloc/auth_bloc.dart';
import '../choose_org_filter.dart';

class ChooseOrgScreen extends StatefulWidget {
  final UserEntity user;

  const ChooseOrgScreen({super.key, required this.user});

  @override
  State<ChooseOrgScreen> createState() => _ChooseOrgScreenState();
}

class _ChooseOrgScreenState extends State<ChooseOrgScreen> {
  List<GitHubOrgInfo> _allOrgs = [];
  GitHubOrgInfo? _selectedOrg;
  OrgFilter _currentFilter = OrgFilter.all;
  bool _isDialogShowing = false;

  @override
  void initState() {
    super.initState();
    _allOrgs = widget.user.allOrganizations ?? [];

    if (_allOrgs.isNotEmpty) {
      // Prefer previously selected organization if still present
      if (widget.user.currentOrganizationLogin != null) {
        final existingMatch = _allOrgs.where(
          (currentOrganization) =>
              currentOrganization.login == widget.user.currentOrganizationLogin,
        );
        _selectedOrg = existingMatch.isNotEmpty
            ? existingMatch.first
            : _allOrgs.first;
      } else {
        _selectedOrg = _allOrgs.first;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshOrganizations();
    });
  }

  void _applyOrganizations(UserEntity user) {
    final next = user.allOrganizations ?? const <GitHubOrgInfo>[];
    setState(() {
      _allOrgs = next;
      _selectedOrg = reconcileOrgSelection(
        selected: _selectedOrg,
        visible: _allOrgs,
      );
    });
  }

  bool get _canContinue => canContinueOrganizationSelection(
    organizations: _allOrgs,
    selected: _selectedOrg,
    currentOrganizationId: widget.user.currentOrganizationId,
    currentOrganizationLogin: widget.user.currentOrganizationLogin,
  );

  bool _isAdmin(GitHubOrgInfo org) => isOrgAdminRole(org);

  List<GitHubOrgInfo> get _filteredOrgs =>
      filterOrganizations(_allOrgs, _currentFilter);

  void _onFilterSelected(OrgFilter filter) {
    setState(() {
      _currentFilter = filter;
      final visible = filterOrganizations(_allOrgs, filter);
      _selectedOrg = reconcileOrgSelection(
        selected: _selectedOrg,
        visible: visible,
      );
    });
  }

  int get _adminCount => _allOrgs.where(_isAdmin).length;
  int get _memberCount => _allOrgs.where((org) => !_isAdmin(org)).length;

  void _onContinue() {
    if (!_canContinue || _selectedOrg == null) return;

    context.read<AuthBloc>().add(
      AuthUpdateOrganization(user: widget.user, selectedOrg: _selectedOrg!),
    );
  }

  void _showLoadingDialog() {
    if (_isDialogShowing) return;
    _isDialogShowing = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: CircularProgressIndicator(color: AppColors.accentOf(context)),
      ),
    );
  }

  void _dismissLoadingDialog() {
    if (_isDialogShowing && mounted) {
      _isDialogShowing = false;
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showAlertDialog(
      context: context,
      title: 'Sign out?',
      description:
          'Are you sure you want to sign out and choose a different GitHub account?',
    );

    if (shouldSignOut == true && mounted) {
      context.read<AuthBloc>().add(AuthLogOut());
    }
  }

  void _refreshOrganizations() {
    context.read<AuthBloc>().add(AuthOrgVerification(widget.user));
  }

  @override
  Widget build(BuildContext context) {
    if (_allOrgs.isEmpty) {
      return _buildNoOrganizationsScaffold(context);
    }

    final selectedIsAdmin = _selectedOrg != null && _isAdmin(_selectedOrg!);

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthOrgUpdating) {
          _showLoadingDialog();
        } else if (state is AuthOrgUpdateSuccess) {
          _dismissLoadingDialog();

          // Navigate based on the selected organization's role
          if (_selectedOrg != null && _isAdmin(_selectedOrg!)) {
            context.goHome();
          } else {
            context.goMemberOnly(user: state.user, selectedOrg: _selectedOrg);
          }
        } else if (state is AuthOrgUpdateFailure) {
          _dismissLoadingDialog();
          showAppError(context, state.message);
        } else if (state is AuthFailure) {
          _dismissLoadingDialog();
          showAppError(context, state.message);
        } else if (state is AuthOrgSuccess) {
          _applyOrganizations(state.user);
        } else if (state is AuthOrgAdminSuccess || state is AuthOrgMember) {
          final user = (state as AuthenticatedState).user;
          _applyOrganizations(user);
        } else if (state is AuthOrgError) {
          showAppError(context, state.message);
        } else if (state is AuthLogoutSuccess) {
          context.goAuth();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.pageOf(context),
        appBar: AppBar(
          backgroundColor: AppColors.pageOf(context),
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: Navigator.of(context).canPop(),
          title: Text(
            'Select Organization',
            style: AppTextStyles.title.copyWith(
              color: AppColors.headingOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.refresh_rounded,
                color: AppColors.mutedOf(context),
              ),
              tooltip: 'Retry',
              onPressed: _refreshOrganizations,
            ),
            IconButton(
              icon: Icon(
                Icons.logout_rounded,
                color: AppColors.mutedOf(context),
              ),
              tooltip: 'Sign Out',
              onPressed: _confirmSignOut,
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header illustration & title
                          _buildHeader(),
                          const SizedBox(height: AppSpacing.lg),

                          // Filter chips (All / Admin / Member)
                          if (_allOrgs.length > 1) ...[
                            _buildFilterChips(),
                            const SizedBox(height: AppSpacing.md),
                          ],

                          // Organization list
                          if (_filteredOrgs.isEmpty) ...[
                            _buildEmptyState(),
                          ] else ...[
                            ..._filteredOrgs.map(_buildOrgCard),
                          ],
                          const SizedBox(height: AppSpacing.md),

                          // Role insight card
                          if (_selectedOrg != null) ...[
                            _buildRoleInsightCard(selectedIsAdmin),
                            const SizedBox(height: AppSpacing.md),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Bar
                  _buildBottomBar(selectedIsAdmin),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.lgBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.pillOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.corporate_fare_rounded,
              color: AppColors.accentOf(context),
              size: 26,
            ),
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose Your Organization',
                  style: AppTextStyles.title.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingOf(context),
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Select an organization to work with. Your permissions and available tools adapt automatically based on your role.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All (${_allOrgs.length})',
            filter: OrgFilter.all,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Admin ($_adminCount)',
            filter: OrgFilter.admin,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Member ($_memberCount)',
            filter: OrgFilter.member,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String label, required OrgFilter filter}) {
    final isSelected = _currentFilter == filter;
    return ChoiceChip(
      key: ValueKey('org-filter-$filter'),
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _onFilterSelected(filter),
      selectedColor: AppColors.pillOf(context),
      backgroundColor: AppColors.cardOf(context),
      labelStyle: AppTextStyles.caption.copyWith(
        color: isSelected
            ? AppColors.accentOf(context)
            : AppColors.mutedOf(context),
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: isSelected
            ? AppColors.accentOf(context)
            : AppColors.borderOf(context),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
    );
  }

  Widget _buildOrgCard(GitHubOrgInfo org) {
    final isSelected = _selectedOrg?.id == org.id;
    final isAdmin = _isAdmin(org);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.accentSoftOf(context)
            : AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(
          color: isSelected
              ? AppColors.accentOf(context)
              : AppColors.borderOf(context),
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColors.accentOf(context).withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedOrg = org;
          });
        },
        borderRadius: AppRadius.mdBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Org Avatar
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: org.avatarUrl.isNotEmpty
                    ? Image.network(
                        org.avatarUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildFallbackAvatar(org),
                      )
                    : _buildFallbackAvatar(org),
              ),
              SizedBox(width: AppSpacing.md),

              // Org Name and state
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      org.login,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.headingOf(context),
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        _buildRoleBadge(isAdmin),
                        if (org.state != null &&
                            org.state!.isNotEmpty &&
                            org.state != 'active') ...[
                          SizedBox(width: 6),
                          Text(
                            org.state!,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedOf(context),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Selection Radio indicator
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accentOf(context)
                        : AppColors.borderOf(context),
                    width: isSelected ? 6 : 1.5,
                  ),
                  color: isSelected
                      ? AppColors.cardOf(context)
                      : AppColors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAdmin
            ? AppColors.pillOf(context)
            : AppColors.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin ? Icons.shield_rounded : Icons.person_rounded,
            size: 13,
            color: isAdmin
                ? AppColors.accentOf(context)
                : AppColors.mutedOf(context),
          ),
          const SizedBox(width: 4),
          Text(
            isAdmin ? 'Admin' : 'Member',
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isAdmin
                  ? AppColors.accentOf(context)
                  : AppColors.mutedOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackAvatar(GitHubOrgInfo org) {
    final letter = org.login.isNotEmpty ? org.login[0].toUpperCase() : 'O';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.pillOf(context),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: AppTextStyles.title.copyWith(
          color: AppColors.accentOf(context),
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildRoleInsightCard(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isAdmin
            ? AppColors.accentSoftOf(context)
            : AppColors.softSurfaceOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        border: Border.all(
          color: isAdmin
              ? AppColors.accentOf(context).withValues(alpha: 0.3)
              : AppColors.borderOf(context),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isAdmin ? Icons.admin_panel_settings_rounded : Icons.badge_outlined,
            color: isAdmin
                ? AppColors.accentOf(context)
                : AppColors.mutedOf(context),
            size: 24,
          ),
          SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Admin Access' : 'Member Access',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.headingOf(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  isAdmin
                      ? 'You can create workspaces, manage teams, assign repository access, and invite new members.'
                      : 'You will enter this organization as a team member. You can access teams and workspaces you are assigned to.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mutedOf(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 40,
            color: AppColors.mutedOf(context),
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            'No organizations match the selected filter.',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(bool selectedIsAdmin) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        border: Border(
          top: BorderSide(color: AppColors.borderOf(context), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.headingOf(context).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: PrimaryButton(
        text: _selectedOrg != null
            ? (selectedIsAdmin ? 'Continue as Admin' : 'Continue as Member')
            : 'Select an Organization',
        onPressed: _canContinue ? _onContinue : null,
        icon: Icon(
          Icons.arrow_forward_rounded,
          color: AppColors.onPrimaryFillOf(context),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildNoOrganizationsScaffold(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthOrgSuccess) {
          setState(() {
            _allOrgs = state.user.allOrganizations ?? [];
            _selectedOrg = _allOrgs.isNotEmpty ? _allOrgs.first : null;
          });
        } else if (state is AuthNoOrganization) {
          context.goNoOrganization(state.user);
        } else if (state is AuthOrgError) {
          showAppError(context, state.message);
        } else if (state is AuthFailure) {
          showAppError(context, state.message);
        } else if (state is AuthLogoutSuccess) {
          context.goAuth();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.pageOf(context),
        appBar: AppBar(
          backgroundColor: AppColors.pageOf(context),
          elevation: 0,
          title: Text(
            'Select Organization',
            style: AppTextStyles.title.copyWith(
              color: AppColors.headingOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.logout_rounded,
                color: AppColors.mutedOf(context),
              ),
              tooltip: 'Sign Out',
              onPressed: _confirmSignOut,
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.domain_disabled_outlined,
                    size: 48,
                    color: AppColors.mutedOf(context),
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'No organizations available',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.title.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingOf(context),
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'We could not find any GitHub organizations for this account. '
                    'Refresh to sync from GitHub or sign out to use another account.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      text: 'Refresh',
                      onPressed: _refreshOrganizations,
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: AppColors.onPrimaryFillOf(context),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
