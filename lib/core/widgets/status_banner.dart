import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';

enum BannerType { error, success, info }

/// Блок із повідомленням для користувача (помилка, успіх, підказка)
/// та необов'язковою дією.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.type = BannerType.error,
    this.action,
  });

  final String message;
  final BannerType type;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData icon) = switch (type) {
      BannerType.error => (
          const Color(0xFFB91C1C),
          const Color(0xFFFEF2F2),
          Icons.error_outline_rounded,
        ),
      BannerType.success => (
          AppColors.success,
          AppColors.successBg,
          Icons.check_circle_outline_rounded,
        ),
      BannerType.info => (
          AppColors.info,
          AppColors.infoBg,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: TextStyle(color: fg, fontSize: 13)),
                if (action != null) ...[const SizedBox(height: 6), action!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
