import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class CallParticipantAvatar extends StatelessWidget {
  final String displayName;
  final String? imageUrl;
  final double radius;
  final Color? backgroundColor;

  const CallParticipantAvatar({
    super.key,
    required this.displayName,
    this.imageUrl,
    this.radius = 64,
    this.backgroundColor,
  });

  String get _initials {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.length >= 2
        ? trimmed.substring(0, 2).toUpperCase()
        : trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
  final bg = backgroundColor ?? theme.colorScheme.primaryContainer;
    final url = imageUrl?.trim() ?? '';
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage:
          url.isNotEmpty ? CachedNetworkImageProvider(url) : null,
      child: url.isNotEmpty
          ? null
          : Text(
              _initials,
              style: AppTextStyles.title.copyWith(
                fontSize: radius * 0.55,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
    );
  }
}

class CallCenteredHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget avatar;
  final String? timerLabel;

  const CallCenteredHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.avatar,
    this.timerLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        avatar,
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.title.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (timerLabel != null) ...[
          const SizedBox(height: 6),
          Text(
            timerLabel!,
            style: AppTextStyles.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class CallBottomControlsBar extends StatelessWidget {
  final List<CallControlButtonSpec> actions;

  const CallBottomControlsBar({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final action in actions)
              _CallControlButton(spec: action),
          ],
        ),
      ),
    );
  }
}

class CallControlButtonSpec {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool emphasized;

  const CallControlButtonSpec({
    required this.icon,
    required this.label,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
    this.emphasized = false,
  });
}

class _CallControlButton extends StatelessWidget {
  final CallControlButtonSpec spec;

  const _CallControlButton({required this.spec});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = spec.backgroundColor ??
        (spec.emphasized
            ? theme.colorScheme.error
            : theme.colorScheme.surfaceContainerHighest);
    final fg = spec.foregroundColor ??
        (spec.emphasized
            ? theme.colorScheme.onError
            : theme.colorScheme.onSurface);

    return Semantics(
      button: true,
      label: spec.label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: bg,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: spec.onTap,
              child: SizedBox(
                width: spec.emphasized ? 64 : 56,
                height: spec.emphasized ? 64 : 56,
                child: Icon(spec.icon, color: fg, size: spec.emphasized ? 30 : 26),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            spec.label,
            style: AppTextStyles.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width column with centered children (fixes material_ui Column defaults).
class CallScreenBody extends StatelessWidget {
  final Widget top;
  final Widget center;
  final Widget bottom;
  final Color? backgroundColor;

  const CallScreenBody({
    super.key,
    required this.top,
    required this.center,
    required this.bottom,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor ?? Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              top,
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: center,
                  ),
                ),
              ),
              bottom,
            ],
          ),
        ),
      ),
    );
  }
}