import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter/material.dart';

/// Simple workspace profile / details screen (unstyled placeholder for now).
class WorkspaceInfoScreen extends StatelessWidget {
  final WorkspaceEntity workspace;

  const WorkspaceInfoScreen({super.key, required this.workspace});

  String _initials(String name) {
    if (name.trim().isEmpty) return 'WS';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (name.length >= 2) return name.substring(0, 2).toUpperCase();
    return name.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;
    final repoLabel = workspace.repositoryName.startsWith('http')
        ? workspace.repositoryName
        : 'github.com/${workspace.repositoryName}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workspace details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 80,
                height: 80,
                child: hasAvatar
                    ? CachedNetworkImage(
                        imageUrl: workspace.avatarUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => _InitialsBox(
                          initials: _initials(workspace.name),
                        ),
                        errorWidget: (context, url, error) => _InitialsBox(
                          initials: _initials(workspace.name),
                        ),
                      )
                    : _InitialsBox(initials: _initials(workspace.name)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Name',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            workspace.name,
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.headingTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Description',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            workspace.description.trim().isEmpty
                ? 'No description'
                : workspace.description,
            style: AppTextStyles.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Repository',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            repoLabel,
            style: AppTextStyles.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialsBox extends StatelessWidget {
  final String initials;

  const _InitialsBox({required this.initials});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primaryContainer,
      child: Center(
        child: Text(
          initials,
          style: AppTextStyles.title.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
    );
  }
}
