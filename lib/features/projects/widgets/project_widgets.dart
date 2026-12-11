import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/widgets/status_chip.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';

/// Обкладинка проєкту: зображення з Firebase Storage або заглушка.
class ProjectCover extends StatelessWidget {
  const ProjectCover({super.key, this.url, this.height = 120});

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: double.infinity,
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.home_work_outlined,
        size: 36,
        color: AppColors.primary,
      ),
    );
    final link = url;
    if (link == null || link.isEmpty) return placeholder;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Image.network(
        link,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}

/// Бейдж статусу проєкту.
class ProjectStatusChip extends StatelessWidget {
  const ProjectStatusChip({super.key, required this.status});

  final ProjectStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      ProjectStatus.planned => (AppColors.textSecondary, AppColors.track),
      ProjectStatus.inProgress => (AppColors.info, AppColors.infoBg),
      ProjectStatus.completed => (AppColors.success, AppColors.successBg),
    };
    return StatusChip(
      label: status.label.toUpperCase(),
      color: fg,
      background: bg,
    );
  }
}
