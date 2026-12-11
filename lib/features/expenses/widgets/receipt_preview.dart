import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';

/// Фото чека з Firebase Storage або заглушка, якщо чека немає.
class ReceiptPreview extends StatelessWidget {
  const ReceiptPreview({super.key, this.url, this.height = 180});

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
        Icons.receipt_long_outlined,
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
