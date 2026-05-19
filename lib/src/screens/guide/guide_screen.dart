import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';
import '../account/manage_children_screen.dart';
import '../education/education_screen.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  static const routeName = '/guide';

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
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
        title: 'Panduan Langkah',
        bottomTab: AppBottomTab.education,
        fallbackRoute: EducationScreen.routeName,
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
    final steps = content.guidesForDisease(selectedDiseaseId);

    if (steps.isEmpty) {
      return AppShell(
        title: 'Panduan Langkah',
        bottomTab: AppBottomTab.education,
        fallbackRoute: EducationScreen.routeName,
        child: Center(
          child: AppEmptyState(
            message: 'Belum ada panduan untuk ${selectedDisease.name}.',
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
          DiseaseSearchField(controller: _searchController),
          const SizedBox(height: 12),
          DiseaseSelector(
            diseases: diseases,
            selectedDiseaseId: selectedDiseaseId,
            onSelected: (value) {
              setState(() {
                _selectedDiseaseId = value;
              });
            },
          ),
          const SizedBox(height: 12),
          Text(
            selectedDisease.name,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedDisease.subtitle,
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
