import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A small outlined tag with an icon and a word, so meaning never rests on
/// colour alone. A [width] keeps a column of tags aligned.
class OutlineTag extends StatelessWidget {
  const OutlineTag({super.key, required this.label, required this.icon, this.width});

  final String label;
  final IconData icon;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hairline),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ink),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.labelMedium, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
