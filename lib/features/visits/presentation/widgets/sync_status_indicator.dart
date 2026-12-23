import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

class SyncStatusIndicator extends StatelessWidget {
  const SyncStatusIndicator({super.key, required this.status});
  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, background, icon) = switch (status) {
      SyncStatus.pending =>
        (AppColors.pending, AppColors.pendingBackground, Icons.schedule_rounded),
      SyncStatus.synced =>
        (AppColors.success, AppColors.successBackground, Icons.check_circle_rounded),
      SyncStatus.failed =>
        (AppColors.error, AppColors.errorBackground, Icons.error_outline_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background.withValues(alpha:Theme.of(context).brightness == Brightness.dark ? 0.18 : 1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: AppTextStyles.small.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
