import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../education/education_screen.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const routeName = '/guide';

  @override
  Widget build(BuildContext context) {
    const steps = <GuideStep>[
      GuideStep(
        number: 1,
        title: 'Tetap tenang dan amankan area',
        description:
            'Pindahkan benda keras atau tajam di sekitar anak agar tidak menambah risiko cedera.',
        icon: Icons.self_improvement_rounded,
      ),
      GuideStep(
        number: 2,
        title: 'Posisikan anak miring ke samping',
        description:
            'Recovery position membantu menjaga jalan napas tetap terbuka saat anak tidak sepenuhnya sadar.',
        icon: Icons.screen_rotation_alt_rounded,
      ),
      GuideStep(
        number: 3,
        title: 'Longgarkan pakaian yang ketat',
        description:
            'Terutama di sekitar leher agar pernapasan tidak terganggu dan anak lebih nyaman.',
        icon: Icons.checkroom_rounded,
      ),
      GuideStep(
        number: 4,
        title: 'Jangan masukkan apa pun ke mulut',
        description:
            'Hindari sendok, jari, atau obat oral saat kejang masih berlangsung karena bisa melukai.',
        icon: Icons.do_not_disturb_alt_rounded,
      ),
      GuideStep(
        number: 5,
        title: 'Catat durasi dan gejala',
        description:
            'Setelah kejang selesai, simpan waktu mulai, durasi, suhu tubuh, dan tindakan yang sudah dilakukan.',
        icon: Icons.timer_outlined,
      ),
    ];

    return AppShell(
      title: 'Panduan Langkah',
      bottomTab: AppBottomTab.education,
      fallbackRoute: EducationScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            'Langkah Penanganan\nPertama Kejang Demam',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.3,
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
                      decoration: BoxDecoration(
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
                        '${step.title}.',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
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
