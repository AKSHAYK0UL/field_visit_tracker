import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class EmptyVisitsView extends StatelessWidget {
  const EmptyVisitsView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront_outlined, size: 34, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text('No visits recorded today', style: AppTextStyles.title.copyWith(color: colorScheme.onSurface)),
            const SizedBox(height: 8),
            Text(
              'Your shop visits will appear here. Add your first visit to get started.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
