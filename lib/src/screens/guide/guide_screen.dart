import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../education/education_screen.dart';

Color _guideAccentForNumber(int number) {
  const palette = <Color>[
    AppColors.primary,
    AppColors.accent,
    AppColors.success,
    AppColors.warning,
  ];
  return palette[(number - 1) % palette.length];
}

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
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        itemCount: steps.length + 1,
        separatorBuilder: (context, index) =>
            SizedBox(height: index == 0 ? 16 : 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _GuideHeader();
          }

          final step = steps[index - 1];
          return _GuideStepCard(step: step);
        },
      ),
    );
  }
}

class _GuideHeader extends StatelessWidget {
  const _GuideHeader();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Langkah Penanganan Pertama Kejang Demam',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ikuti langkah berikut secara berurutan agar penanganan awal tetap aman dan jelas.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({required this.step});

  final GuideStep step;

  @override
  Widget build(BuildContext context) {
    final accent = _guideAccentForNumber(step.number);
    final imageBytes = step.imageBytes;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D17324D),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              '${step.number}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.28,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (step.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    step.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _GuideImageFrame(accent: accent, imageBytes: imageBytes),
        ],
      ),
    );
  }
}

class _GuideImageFrame extends StatelessWidget {
  const _GuideImageFrame({required this.accent, required this.imageBytes});

  final Color accent;
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageBytes == null
          ? Icon(
              Icons.image_outlined,
              color: accent.withValues(alpha: 0.65),
              size: 32,
            )
          : Image.memory(imageBytes!, fit: BoxFit.cover, gaplessPlayback: true),
    );
  }
}
