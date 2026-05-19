import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../education/education_screen.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const routeName = '/guide';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final steps = content.primaryGuideSteps;

    if (steps.isEmpty) {
      return AppShell(
        title: 'Panduan Langkah',
        bottomTab: AppBottomTab.education,
        fallbackRoute: EducationScreen.routeName,
        child: const Center(
          child: AppEmptyState(
            message: 'Belum ada panduan langkah kejang demam.',
          ),
        ),
      );
    }

    return AppShell(
      title: 'Panduan Langkah',
      bottomTab: AppBottomTab.education,
      fallbackRoute: EducationScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            'Langkah penanganan pertama kejang demam',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ikuti langkah berikut secara berurutan untuk membantu menjaga anak tetap aman selama kejadian berlangsung.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          ...steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${step.number}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        step.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(step.icon, color: AppColors.primary, size: 42),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
