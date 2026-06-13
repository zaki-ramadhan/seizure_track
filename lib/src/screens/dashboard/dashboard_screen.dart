import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../theme/app_colors.dart';
import '../../state/app_session.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../education/education_screen.dart';
import '../guide/guide_screen.dart';
import '../incident/incident_screen.dart';
import '../notifications/notifications_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  static const routeName = '/dashboard';
  static const _heroImagePath = 'assets/img/parent-child.png';

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AppFeedback.showQueuedIfAny(
        context,
        delay: AppFeedback.queuedRouteTransitionDelay,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    final features = <FeatureItem>[
      const FeatureItem(
        title: 'Edukasi',
        subtitle: '',
        icon: Icons.menu_book_rounded,
        routeName: EducationScreen.routeName,
        tint: AppColors.primary,
      ),
      const FeatureItem(
        title: 'Panduan Langkah',
        subtitle: '',
        icon: Icons.fact_check_outlined,
        routeName: GuideScreen.routeName,
        tint: AppColors.secondary,
      ),
      const FeatureItem(
        title: 'Catatan Kejadian',
        subtitle: '',
        icon: Icons.edit_note_rounded,
        routeName: IncidentScreen.routeName,
        tint: AppColors.accent,
      ),
      const FeatureItem(
        title: 'Notifikasi',
        subtitle: '',
        icon: Icons.notifications_active_outlined,
        routeName: NotificationsScreen.routeName,
        tint: AppColors.success,
      ),
    ];

    return AppShell(
      title: 'Beranda',
      showBackButton: false,
      bottomTab: AppBottomTab.home,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          HeroInfoCard(
            title: 'Selamat datang,\nIbu ${session.parentName}',
            titleStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
            description:
                'Tetap tenang dan sigap saat anak mengalami kejang demam dengan panduan yang terstruktur.',
            child: SizedBox(
              width: 170,
              height: 184,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    right: -12,
                    bottom: -26,
                    child: Image.asset(
                      DashboardScreen._heroImagePath,
                      width: 208,
                      height: 208,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Fitur Utama',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            itemCount: features.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, index) {
              final item = features[index];
              return FeatureMenuCard(
                item: item,
                onTap: () {
                  Navigator.pushNamed(context, item.routeName);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
