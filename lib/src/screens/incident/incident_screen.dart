import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:intl/intl.dart';

import '../../models/incident_record.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../utils/app_picker_helpers.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../account/manage_children_screen.dart';
import 'incident_history_screen.dart';

class IncidentScreen extends StatefulWidget {
  const IncidentScreen({super.key});

  static const routeName = '/incident';

  @override
  State<IncidentScreen> createState() => _IncidentScreenState();
}

class _IncidentScreenState extends State<IncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController(text: '12 Mei 2026');
  final _timeController = TextEditingController(text: '10:15');
  final _temperatureController = TextEditingController(text: '39.2');
  final _otherActionController = TextEditingController();
  final _notesController = TextEditingController();
  final _durationNotifier = ValueNotifier<String?>('1 - 3 menit');
  final _cacheService = LocalCacheService();
  bool _submitted = false;
  bool _isSubmitting = false;

  final Set<String> selectedActions = {'Miringkan badan', 'Longgarkan pakaian'};

  final List<String> actions = const [
    'Miringkan badan',
    'Longgarkan pakaian',
    'Kompres hangat',
    'Memberikan obat penurun panas',
    'Lainnya',
  ];

  final List<String> durationOptions = const [
    'Di bawah 1 menit',
    '1 - 3 menit',
    '3 - 5 menit',
    '5 - 10 menit',
    '10 - 15 menit',
    '15 - 30 menit',
    '30 - 45 menit',
    '45 menit - 1 jam',
    'Lebih dari 1 jam',
  ];

  @override
  void dispose() {
    _dateController.dispose();
    _timeController.dispose();
    _temperatureController.dispose();
    _otherActionController.dispose();
    _notesController.dispose();
    _durationNotifier.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
    });

    final isFormValid = _formKey.currentState!.validate();
    final hasAction = selectedActions.isNotEmpty;
    if (!isFormValid || !hasAction) {
      return;
    }
    final session = AppSessionScope.of(context);
    final activeChild = session.activeChild;
    if (activeChild == null) {
      AppFeedback.warning(
        context,
        'Pilih atau tambahkan data anak terlebih dahulu.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final actionItems = [
      ...selectedActions.where((item) => item != 'Lainnya'),
      if (selectedActions.contains('Lainnya'))
        'Lainnya: ${_otherActionController.text.trim()}',
    ];

    try {
      await _cacheService.saveIncidentRecord(
        IncidentRecord(
          childId: activeChild.id,
          childName: activeChild.name,
          date: _dateController.text.trim(),
          time: _timeController.text.trim(),
          duration: _durationNotifier.value ?? '',
          temperature: _temperatureController.text.trim(),
          actions: actionItems,
          notes: _notesController.text.trim(),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });
      AppFeedback.error(
        context,
        'Catatan kejadian belum bisa disimpan. Coba lagi.',
      );
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });
    AppFeedback.success(context, 'Catatan kejadian berhasil disimpan offline.');

    setState(() {
      _submitted = false;
      selectedActions
        ..clear()
        ..addAll(const ['Miringkan badan', 'Longgarkan pakaian']);
    });
    _durationNotifier.value = durationOptions[2];
    _otherActionController.clear();
    _notesController.clear();
  }

  Future<void> _pickDate() async {
    final formatter = DateFormat('d MMMM yyyy', 'id_ID');
    final initialDate =
        DateTime.tryParse(_dateController.text) ??
        _tryParseLocalizedDate(formatter, _dateController.text) ??
        DateTime(2026, 5, 12);
    final picked = await AppPickerHelpers.pickDate(
      context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) {
      return;
    }

    _dateController.text = formatter.format(picked);
  }

  Future<void> _pickTime() async {
    final currentParts = _timeController.text.split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(currentParts.first) ?? 10,
      minute: currentParts.length > 1
          ? int.tryParse(currentParts[1]) ?? 15
          : 15,
    );
    final selectedTime = await AppPickerHelpers.pickTime(
      context,
      initialTime: initialTime,
    );
    if (selectedTime == null) {
      return;
    }
    final hours = selectedTime.hour.toString().padLeft(2, '0');
    final minutes = selectedTime.minute.toString().padLeft(2, '0');
    _timeController.text = '$hours:$minutes';
  }

  DateTime? _tryParseLocalizedDate(DateFormat formatter, String value) {
    try {
      return formatter.parse(value);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    final childProfiles = session.childProfiles;
    final checkboxStyle = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500);
    final needsOtherAction = selectedActions.contains('Lainnya');

    return AppShell(
      title: 'Catatan Kejadian',
      bottomTab: AppBottomTab.incident,
      fallbackRoute: '/dashboard',
      actions: [
        _IncidentHistoryActionButton(
          childId: session.activeChildId,
          onTap: () {
            Navigator.pushNamed(context, IncidentHistoryScreen.routeName);
          },
        ),
      ],
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (childProfiles.isEmpty) ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Belum ada data anak',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Silakan tambahkan data anak terlebih dahulu agar catatan kejadian bisa disimpan.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppPrimaryButton(
                      label: 'Tambah Anak',
                      icon: Icons.add_rounded,
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          ManageChildrenScreen.routeName,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (childProfiles.isNotEmpty) ...[
              AppDropdownField<String>(
                label: 'Pilih data anak',
                isRequired: true,
                value: session.activeChildId,
                items: childProfiles
                    .map(
                      (child) => DropdownItem<String>(
                        value: child.id,
                        child: Text(child.name),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) async {
                  if (value == null || value == session.activeChildId) {
                    return;
                  }
                  final selectedChild = childProfiles.firstWhere(
                    (child) => child.id == value,
                  );
                  final message = await session.selectActiveChild(value);
                  if (!context.mounted) {
                    return;
                  }
                  if (message != null) {
                    AppFeedback.error(context, message);
                    return;
                  }
                  AppFeedback.success(
                    context,
                    '${selectedChild.name} sekarang menjadi anak aktif.',
                  );
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Data anak wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 16),
            ],
            if (session.activeChild != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.child_care_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Catatan ini disimpan untuk ${session.activeChild!.name}.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppSecondaryButton(
                label: 'Lihat Riwayat Catatan',
                icon: Icons.history_rounded,
                foregroundColor: AppColors.primary,
                borderColor: AppColors.primary.withValues(alpha: 0.18),
                backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                onPressed: () {
                  Navigator.pushNamed(context, IncidentHistoryScreen.routeName);
                },
              ),
              const SizedBox(height: 16),
            ],
            AppTextField(
              label: 'Tanggal Kejadian',
              hintText: '12 Mei 2026',
              controller: _dateController,
              textInputAction: TextInputAction.next,
              readOnly: true,
              isRequired: true,
              onTap: _pickDate,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
              validator: (value) => FormValidators.requiredField(
                value,
                label: 'Tanggal kejadian',
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Jam Kejadian',
              hintText: '10:15',
              controller: _timeController,
              readOnly: true,
              textInputAction: TextInputAction.next,
              isRequired: true,
              onTap: _pickTime,
              suffixIcon: const Icon(Icons.access_time_rounded),
              validator: (value) =>
                  FormValidators.requiredField(value, label: 'Jam kejadian'),
            ),
            const SizedBox(height: 16),
            _DurationDropdown(
              valueListenable: _durationNotifier,
              items: durationOptions,
              onChanged: (value) {
                _durationNotifier.value = value;
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Suhu Tubuh Anak',
              hintText: '39.2 °C',
              controller: _temperatureController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              isRequired: true,
              suffixIcon: const Icon(Icons.thermostat_rounded),
              validator: FormValidators.temperature,
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  text: 'Tindakan yang Dilakukan',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  children: const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...actions.map(
              (item) => Theme(
                data: Theme.of(context).copyWith(
                  checkboxTheme: const CheckboxThemeData(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -3),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  value: selectedActions.contains(item),
                  activeColor: AppColors.primary,
                  title: Text(item, style: checkboxStyle),
                  checkboxShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    setState(() {
                      if (value ?? false) {
                        selectedActions.add(item);
                      } else {
                        selectedActions.remove(item);
                        if (item == 'Lainnya') {
                          _otherActionController.clear();
                        }
                      }
                    });
                  },
                ),
              ),
            ),
            if (needsOtherAction) ...[
              AppTextField(
                label: 'Tindakan lainnya',
                hintText: 'Tulis tindakan manual...',
                controller: _otherActionController,
                textInputAction: TextInputAction.next,
                isRequired: true,
                validator: (value) {
                  if (!needsOtherAction) {
                    return null;
                  }
                  return FormValidators.requiredField(
                    value,
                    label: 'Tindakan lainnya',
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
            if (_submitted && selectedActions.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Pilih minimal satu tindakan.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            AppTextField(
              label: 'Catatan Tambahan',
              hintText: 'Tuliskan catatan tambahan...',
              controller: _notesController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              validator: (value) {
                if ((value ?? '').trim().length > 250) {
                  return 'Catatan tambahan maksimal 250 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: 'Simpan',
              loadingLabel: 'Menyimpan catatan...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _IncidentHistoryActionButton extends StatelessWidget {
  const _IncidentHistoryActionButton({
    required this.childId,
    required this.onTap,
  });

  final String? childId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<IncidentRecord>>(
      future: childId == null
          ? Future.value(const [])
          : LocalCacheService().getIncidentRecordsByChildId(childId!),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return IconButton(
          onPressed: onTap,
          icon: _AppBarBadgeIcon(icon: Icons.history_rounded, count: count),
        );
      },
    );
  }
}

class _AppBarBadgeIcon extends StatelessWidget {
  const _AppBarBadgeIcon({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (count > 0)
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              constraints: const BoxConstraints(minWidth: 16),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DurationDropdown extends StatelessWidget {
  const _DurationDropdown({
    required this.valueListenable,
    required this.items,
    required this.onChanged,
  });

  final ValueNotifier<String?> valueListenable;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: 'Durasi Kejang',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            children: [
              TextSpan(
                text: ' *',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField2<String>(
          isExpanded: true,
          valueListenable: valueListenable,
          items: items
              .map(
                (item) => DropdownItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.fromLTRB(8, 16, 4, 16),
          ),
          iconStyleData: const IconStyleData(
            icon: Icon(Icons.keyboard_arrow_down_rounded),
            iconEnabledColor: AppColors.primary,
            iconSize: 24,
          ),
          dropdownStyleData: DropdownStyleData(
            maxHeight: 240,
            offset: const Offset(0, -4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.textSecondary.withValues(alpha: 0.18),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1217324D),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
          ),
          menuItemStyleData: const MenuItemStyleData(
            padding: EdgeInsets.symmetric(horizontal: 16),
          ),
          buttonStyleData: const FormFieldButtonStyleData(
            padding: EdgeInsets.only(left: 2, right: -4),
          ),
          onChanged: onChanged,
          validator: (value) => value == null || value.isEmpty
              ? 'Durasi kejang wajib dipilih.'
              : null,
        ),
      ],
    );
  }
}
