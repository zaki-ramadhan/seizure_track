import 'package:flutter/material.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:day_night_time_picker/day_night_time_picker.dart' as picker;
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:intl/intl.dart';

import '../../models/incident_record.dart';
import '../../services/local_cache_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';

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
  final _durationNotifier = ValueNotifier<String?>('02:30 menit');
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
    '00:30 menit',
    '01:00 menit',
    '02:30 menit',
    '05:00 menit',
    '> 05:00 menit',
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

    setState(() {
      _isSubmitting = true;
    });

    final actionItems = [
      ...selectedActions.where((item) => item != 'Lainnya'),
      if (selectedActions.contains('Lainnya'))
        'Lainnya: ${_otherActionController.text.trim()}',
    ];

    await _cacheService.saveIncidentRecord(
      IncidentRecord(
        date: _dateController.text.trim(),
        time: _timeController.text.trim(),
        duration: _durationNotifier.value ?? '',
        temperature: _temperatureController.text.trim(),
        actions: actionItems,
        notes: _notesController.text.trim(),
      ),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Catatan kejadian berhasil disimpan offline.'),
      ),
    );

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
    final values = await showCalendarDatePicker2Dialog(
      context: context,
      config: CalendarDatePicker2WithActionButtonsConfig(
        calendarType: CalendarDatePicker2Type.single,
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
        selectedDayHighlightColor: AppColors.primary,
        selectedDayTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        dayTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        weekdayLabelTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        controlsTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        todayTextStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
        yearTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        selectedYearTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        lastMonthIcon: const Icon(
          Icons.chevron_left_rounded,
          color: AppColors.primary,
        ),
        nextMonthIcon: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.primary,
        ),
        disableModePicker: true,
        centerAlignModePicker: true,
        firstDayOfWeek: 1,
        buttonPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        cancelButtonTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        okButtonTextStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
      dialogSize: const Size(340, 420),
      borderRadius: BorderRadius.circular(20),
      dialogBackgroundColor: Colors.white,
      value: [initialDate],
    );

    final picked = values?.firstOrNull;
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
    await Navigator.of(context).push(
      picker.showPicker(
        context: context,
        value: picker.Time.fromTimeOfDay(initialTime, 0),
        is24HrFormat: true,
        iosStylePicker: true,
        displayHeader: false,
        minuteInterval: picker.TimePickerInterval.FIVE,
        width: 340,
        borderRadius: 20,
        barrierColor: Colors.black38,
        backgroundColor: Colors.white,
        unselectedColor: AppColors.textSecondary,
        accentColor: AppColors.primary,
        hourLabel: 'jam',
        minuteLabel: 'menit',
        cancelText: 'Batal',
        okText: 'Pilih',
        okStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
        cancelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        onChange: (selectedTime) {
          final hours = selectedTime.hour.toString().padLeft(2, '0');
          final minutes = selectedTime.minute.toString().padLeft(2, '0');
          _timeController.text = '$hours:$minutes';
        },
      ),
    );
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
    final checkboxStyle = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500);
    final needsOtherAction = selectedActions.contains('Lainnya');

    return AppShell(
      title: 'Catatan Kejadian',
      bottomTab: AppBottomTab.incident,
      fallbackRoute: '/dashboard',
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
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
                    visualDensity: VisualDensity.standard,
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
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
          decoration: const InputDecoration(),
          iconStyleData: const IconStyleData(
            icon: Icon(Icons.keyboard_arrow_down_rounded),
            iconEnabledColor: AppColors.primary,
            iconSize: 28,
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
            padding: EdgeInsets.zero,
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
