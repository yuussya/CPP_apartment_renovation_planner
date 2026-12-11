import 'package:flutter/material.dart';

import 'app_card.dart';

/// [AppCard], що реагує на натискання (курсор «рука» у вебі).
class TapCard extends StatelessWidget {
  const TapCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AppCard(padding: padding, child: child),
      ),
    );
  }
}
