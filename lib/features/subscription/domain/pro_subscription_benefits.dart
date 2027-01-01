class ProSubscriptionBenefit {
  final String title;
  final String detail;
  final String iconAsset;

  const ProSubscriptionBenefit({
    required this.title,
    required this.detail,
    required this.iconAsset,
  });
}

abstract final class ProSubscriptionBenefits {
  static const List<ProSubscriptionBenefit> items = [
    ProSubscriptionBenefit(
      title: 'Unlimited workspaces',
      detail: 'Create as many workspaces as you need',
      iconAsset: 'assets/paywall/feature_workspaces.svg',
    ),
    ProSubscriptionBenefit(
      title: 'Full team collaboration',
      detail: 'Work together across every workspace',
      iconAsset: 'assets/paywall/feature_team.svg',
    ),
    ProSubscriptionBenefit(
      title: 'GitHub issues & PR workflows',
      detail: 'Connect and manage without limits',
      iconAsset: 'assets/paywall/feature_github.svg',
    ),
    ProSubscriptionBenefit(
      title: 'Early access & priority',
      detail: 'Be the first to use new pro features',
      iconAsset: 'assets/paywall/feature_priority.svg',
    ),
  ];
}
