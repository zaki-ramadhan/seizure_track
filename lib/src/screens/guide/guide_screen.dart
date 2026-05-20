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

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  static const routeName = '/guide';

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  String? _expandedStepId;

  void _toggleStep(String stepId) {
    setState(() {
      _expandedStepId = _expandedStepId == stepId ? null : stepId;
    });
  }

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
            SizedBox(height: index == 0 ? 18 : 14),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _GuideOverviewCard(totalSteps: steps.length);
          }

          final step = steps[index - 1];
          return _GuideStepTimelineItem(
            step: step,
            isExpanded: _expandedStepId == step.id,
            isLast: index == steps.length,
            onToggle: () => _toggleStep(step.id),
          );
        },
      ),
    );
  }
}

class _GuideOverviewCard extends StatelessWidget {
  const _GuideOverviewCard({required this.totalSteps});

  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return HeroInfoCard(
      title: 'Panduan penanganan pertama',
      description:
          'Ikuti langkah secara berurutan, lalu buka detail yang dibutuhkan agar panduan tetap ringkas dan mudah dibaca.',
      child: Container(
        width: 92,
        height: 92,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.fact_check_outlined,
              color: Colors.white.withValues(alpha: 0.96),
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              '$totalSteps langkah',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideStepTimelineItem extends StatelessWidget {
  const _GuideStepTimelineItem({
    required this.step,
    required this.isExpanded,
    required this.isLast,
    required this.onToggle,
  });

  final GuideStep step;
  final bool isExpanded;
  final bool isLast;
  final VoidCallback onToggle;

  Color _accentForStep() => _guideAccentForNumber(step.number);

  @override
  Widget build(BuildContext context) {
    final accent = _accentForStep();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 36,
          child: Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${step.number}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: isExpanded ? 118 : 90,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _GuideStepCard(
            step: step,
            isExpanded: isExpanded,
            accent: accent,
            onToggle: onToggle,
          ),
        ),
      ],
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({
    required this.step,
    required this.isExpanded,
    required this.accent,
    required this.onToggle,
  });

  final GuideStep step;
  final bool isExpanded;
  final Color accent;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final imageBytes = step.imageBytes;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(
              alpha: isExpanded ? 0.08 : 0.04,
            ),
            blurRadius: isExpanded ? 18 : 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isExpanded
                    ? accent.withValues(alpha: 0.46)
                    : AppColors.border,
              ),
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Langkah ${step.number}',
                                style: Theme.of(
                                  context,
                                ).textTheme.labelMedium?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              step.title,
                              style: Theme.of(
                                context,
                              ).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isExpanded
                              ? accent.withValues(alpha: 0.12)
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: isExpanded ? accent : AppColors.textSecondary,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  if (imageBytes != null) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.memory(
                          imageBytes,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        ),
                      ),
                    ),
                  ],
                  if (isExpanded) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Yang perlu dilakukan',
                            style: Theme.of(
                              context,
                            ).textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            step.description,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
