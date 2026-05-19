import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';
import '../account/manage_children_screen.dart';
import '../dashboard/dashboard_screen.dart';

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});

  static const routeName = '/education';

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  String? _selectedDiseaseId;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
  }

  void _handleSearchChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final session = AppSessionScope.of(context);
    final allowedIds = session.childDiseaseIds;
    final baseDiseases = content.diseases
        .where((item) => allowedIds.contains(item.id))
        .toList();
    final query = _searchController.text.trim().toLowerCase();
    final diseases = baseDiseases.where((item) {
      if (query.isEmpty) {
        return true;
      }
      return item.name.toLowerCase().contains(query);
    }).toList();
    if (diseases.isEmpty) {
      return AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: Center(
          child: AppEmptyState(
            message: query.isNotEmpty
                ? 'Penyakit dengan kata kunci itu tidak ditemukan.'
                : 'Belum ada penyakit yang dipilih untuk anak.',
            actionLabel: query.isNotEmpty ? 'Kosongkan pencarian' : 'Lengkapi data anak',
            onAction: () {
              if (query.isNotEmpty) {
                _searchController.clear();
                return;
              }
              Navigator.pushNamed(context, ManageChildrenScreen.routeName);
            },
          ),
        ),
      );
    }
    final selectedDiseaseId = diseases.any((item) => item.id == _selectedDiseaseId)
        ? _selectedDiseaseId!
        : diseases.first.id;
    final selectedDisease = content.diseaseById(selectedDiseaseId);
    final topics = content.topicsForDisease(selectedDiseaseId);

    if (topics.isEmpty) {
      return AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: Center(
          child: AppEmptyState(
            message: query.isNotEmpty
                ? 'Penyakit dengan kata kunci itu tidak ditemukan.'
                : 'Belum ada konten edukasi untuk ${selectedDisease.name}.',
            actionLabel: query.isNotEmpty ? 'Kosongkan pencarian' : null,
            onAction: query.isNotEmpty ? () => _searchController.clear() : null,
          ),
        ),
      );
    }

    return DefaultTabController(
      key: ValueKey(selectedDiseaseId),
      length: topics.length,
      child: AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: DiseaseSearchField(controller: _searchController),
            ),
            DiseaseSelector(
              diseases: diseases,
              selectedDiseaseId: selectedDiseaseId,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              onSelected: (value) {
                setState(() {
                  _selectedDiseaseId = value;
                });
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        selectedDisease.icon,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedDisease.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedDisease.subtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                            child: Icon(
                              selectedDisease.icon,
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
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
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
                                      crossAxisAlignment: CrossAxisAlignment.start,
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
