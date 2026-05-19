import 'package:flutter/material.dart';

import '../data/app_content.dart';
import '../theme/app_colors.dart';

class DiseaseSelector extends StatelessWidget {
  const DiseaseSelector({
    required this.diseases,
    required this.selectedDiseaseId,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<DiseaseProfile> diseases;
  final String selectedDiseaseId;
  final ValueChanged<String> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (diseases.length <= 1) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: diseases.map((disease) {
          final isSelected = disease.id == selectedDiseaseId;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(disease.name),
              selected: isSelected,
              showCheckmark: false,
              avatar: Icon(
                disease.icon,
                size: 18,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.35)
                      : AppColors.border,
                ),
              ),
              backgroundColor: Colors.white,
              selectedColor: AppColors.primary.withValues(alpha: 0.12),
              onSelected: (_) => onSelected(disease.id),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class DiseaseSearchField extends StatelessWidget {
  const DiseaseSearchField({
    required this.controller,
    this.hintText = 'Cari penyakit...',
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
      ),
    );
  }
}

class DiseaseMultiSelect extends StatelessWidget {
  const DiseaseMultiSelect({
    required this.diseases,
    required this.selectedIds,
    required this.onChanged,
    this.label = 'Penyakit anak',
    this.isRequired = false,
    super.key,
  });

  final List<DiseaseProfile> diseases;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onChanged;
  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            children: isRequired
                ? [
                    TextSpan(
                      text: ' *',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]
                : const [],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: diseases.map((disease) {
            final isSelected = selectedIds.contains(disease.id);
            return FilterChip(
              label: Text(disease.name),
              selected: isSelected,
              avatar: Icon(
                disease.icon,
                size: 18,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
              side: BorderSide(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
              backgroundColor: Colors.white,
              selectedColor: AppColors.primary.withValues(alpha: 0.12),
              onSelected: (value) {
                final next = {...selectedIds};
                if (value) {
                  next.add(disease.id);
                } else {
                  next.remove(disease.id);
                }
                onChanged(next);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class DiseaseLabelChip extends StatelessWidget {
  const DiseaseLabelChip({
    required this.label,
    this.color = AppColors.textSecondary,
    super.key,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
