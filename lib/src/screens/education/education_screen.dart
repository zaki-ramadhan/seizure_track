import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../dashboard/dashboard_screen.dart';

class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  static const routeName = '/education';

  @override
  Widget build(BuildContext context) {
    const topics = <EducationTopic>[
      EducationTopic(
        tabLabel: 'Pengertian',
        title: 'Apa itu kejang demam?',
        description:
            'Kejang demam adalah kejang yang muncul ketika suhu tubuh anak meningkat akibat demam, umumnya pada usia balita.',
        highlightTitle: 'Hal yang perlu diketahui',
        bullets: [
          'Sering terjadi pada anak usia 6 bulan sampai 5 tahun.',
          'Tidak selalu menandakan epilepsi.',
          'Pemantauan suhu dan durasi kejadian sangat penting.',
        ],
      ),
      EducationTopic(
        tabLabel: 'Penyebab',
        title: 'Apa pemicu yang sering muncul?',
        description:
            'Kenaikan suhu tubuh yang cepat lebih sering memicu kejang dibanding angka suhu tertentu saja.',
        highlightTitle: 'Pemicu umum',
        bullets: [
          'Infeksi virus atau bakteri yang menyebabkan demam.',
          'Respons tubuh setelah imunisasi tertentu.',
          'Riwayat keluarga dengan kejang demam.',
        ],
      ),
      EducationTopic(
        tabLabel: 'Tanda Gejala',
        title: 'Tanda yang perlu diwaspadai',
        description:
            'Anak bisa tampak kaku, mata mendelik, tubuh bergetar, atau tidak responsif untuk beberapa saat.',
        highlightTitle: 'Segera cari bantuan bila',
        bullets: [
          'Kejang berlangsung lebih dari 5 menit.',
          'Anak sulit bernapas atau membiru.',
          'Kejang berulang dalam 24 jam.',
        ],
      ),
    ];

    return DefaultTabController(
      length: topics.length,
      child: AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: Column(
          children: [
            const SizedBox(height: 4),
            TabBar(
              dividerColor: AppColors.border,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.2,
              labelColor: AppColors.textPrimary,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              tabs: topics.map((topic) => Tab(text: topic.tabLabel)).toList(),
            ),
            Expanded(
              child: TabBarView(
                children: topics
                    .map(
                      (topic) => ListView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        children: [
                          Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5FAFC),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.sick_outlined,
                              size: 88,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            topic.title,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            topic.description,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  height: 1.55,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topic.highlightTitle,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 14),
                                ...topic.bullets.map(
                                  (bullet) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 5),
                                          child: Icon(
                                            Icons.circle,
                                            size: 7,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            bullet,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.textPrimary,
                                                  height: 1.45,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
