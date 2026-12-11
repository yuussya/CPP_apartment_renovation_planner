import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';

/// Квадратне фото профілю із закругленими кутами та значком камери.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({super.key, this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    final placeholder = Container(
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_outline_rounded,
        size: 32,
        color: AppColors.primary,
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 80,
            height: 80,
            child: (url == null || url.isEmpty)
                ? placeholder
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                    errorBuilder: (_, __, ___) => placeholder,
                  ),
          ),
        ),
        Positioned(
          right: -6,
          bottom: -6,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.photo_camera_rounded,
              size: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
