import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/care_schedule.dart';
import '../../services/device_notification_service.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../utils/app_picker_helpers.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_text_fields.dart';

Future<String?> showCareScheduleFormSheet(
  BuildContext context, {
  required String typeKey,
  CareSchedule? schedule,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _CareScheduleFormSheet(
      typeKey: typeKey,
      schedule: schedule,
      persistOnSubmit: true,
    ),
  );
}

Future<CareSchedule?> showCareScheduleDraftSheet(
  BuildContext context, {
  required String typeKey,
  CareSchedule? schedule,
}) {
  return showModalBottomSheet<CareSchedule>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _CareScheduleFormSheet(
      typeKey: typeKey,
      schedule: schedule,
      persistOnSubmit: false,
    ),
  );
}

class _CareScheduleFormSheet extends StatefulWidget {
  const _CareScheduleFormSheet({
    required this.typeKey,
    required this.persistOnSubmit,
    this.schedule,
  });

  final String typeKey;
  final bool persistOnSubmit;
  final CareSchedule? schedule;

  @override
  State<_CareScheduleFormSheet> createState() => _CareScheduleFormSheetState();
}

class _CareScheduleFormSheetState extends State<_CareScheduleFormSheet> {
  static const _maxMedicineScheduleSpanDays = 90;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _repeatStartDateController = TextEditingController();
  final _repeatEndDateController = TextEditingController();
  final _medicineNameController = TextEditingController();
  final _brandNameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _notesController = TextEditingController();
  final List<TextEditingController> _reminderTimeControllers = [];
  int _timesPerDay = 1;
  bool _isSubmitting = false;

  bool get _isMedicine => widget.typeKey == CareScheduleTypeCatalog.medicine;
  bool get _isEditing => widget.schedule != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.schedule;
    if (existing != null) {
      _titleController.text = existing.title;
      _medicineNameController.text = existing.medicineName;
      _brandNameController.text = existing.brandName;
      _dosageController.text = existing.dosage;
      _notesController.text = existing.notes;
      if (_isMedicine) {
        _timesPerDay = existing.timesPerDay <= 0 ? 1 : existing.timesPerDay;
        _setReminderTimeControllerCount(
          _timesPerDay,
          initialValues: existing.reminderTimes,
        );
        final repeatStartDate = existing.repeatStartDate;
        final repeatEndDate = existing.repeatEndDate;
        if (repeatStartDate != null) {
          _repeatStartDateController.text = DateFormat(
            'd MMMM yyyy',
            'id_ID',
          ).format(repeatStartDate);
        }
        if (repeatEndDate != null) {
          _repeatEndDateController.text = DateFormat(
            'd MMMM yyyy',
            'id_ID',
          ).format(repeatEndDate);
        }
      } else {
        final scheduledAt = existing.scheduledAt;
        if (scheduledAt != null) {
          _dateController.text = DateFormat(
            'd MMMM yyyy',
            'id_ID',
          ).format(scheduledAt);
          _timeController.text =
              '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';
        }
      }
      return;
    }

    if (_isMedicine) {
      _setReminderTimeControllerCount(_timesPerDay);
      final now = DateTime.now();
      _repeatStartDateController.text = DateFormat(
        'd MMMM yyyy',
        'id_ID',
      ).format(now);
      _repeatEndDateController.text = DateFormat(
        'd MMMM yyyy',
        'id_ID',
      ).format(now.add(const Duration(days: 6)));
    } else {
      _titleController.text = 'Kontrol ke dokter';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _repeatStartDateController.dispose();
    _repeatEndDateController.dispose();
    _medicineNameController.dispose();
    _brandNameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    for (final controller in _reminderTimeControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setReminderTimeControllerCount(
    int count, {
    List<String> initialValues = const [],
  }) {
    while (_reminderTimeControllers.length > count) {
      _reminderTimeControllers.removeLast().dispose();
    }
    while (_reminderTimeControllers.length < count) {
      _reminderTimeControllers.add(TextEditingController());
    }
    for (var index = 0; index < _reminderTimeControllers.length; index++) {
      if (index < initialValues.length &&
          _reminderTimeControllers[index].text.trim().isEmpty) {
        _reminderTimeControllers[index].text = initialValues[index];
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await _pickDateValue(
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked == null) {
      return;
    }
    _dateController.text = DateFormat('d MMMM yyyy', 'id_ID').format(picked);
  }

  Future<void> _pickRepeatStartDate() async {
    final now = DateTime.now();
    final currentStart = _parseLocalizedDate(_repeatStartDateController.text);
    final picked = await _pickDateValue(
      initialDate: currentStart ?? now,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    final normalizedPicked = _normalizeDate(picked);
    final currentEnd = _parseLocalizedDate(_repeatEndDateController.text);
    _repeatStartDateController.text = _formatDate(normalizedPicked);
    if (currentEnd == null || currentEnd.isBefore(normalizedPicked)) {
      final suggestedEnd = normalizedPicked.add(const Duration(days: 6));
      _repeatEndDateController.text = _formatDate(
        _clampMedicineEndDate(suggestedEnd, normalizedPicked),
      );
    }
  }

  Future<void> _pickRepeatEndDate() async {
    final now = DateTime.now();
    final repeatStartDate =
        _parseLocalizedDate(_repeatStartDateController.text) ??
        _normalizeDate(now);
    final currentEnd = _parseLocalizedDate(_repeatEndDateController.text);
    final picked = await _pickDateValue(
      initialDate: currentEnd ?? repeatStartDate,
      firstDate: repeatStartDate,
      lastDate: _clampMedicineEndDate(
        repeatStartDate.add(
          const Duration(days: _maxMedicineScheduleSpanDays - 1),
        ),
        repeatStartDate,
      ),
    );
    if (picked == null) {
      return;
    }
    _repeatEndDateController.text = _formatDate(_normalizeDate(picked));
  }

  Future<DateTime?> _pickDateValue({
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return AppPickerHelpers.pickDate(
      context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final current = controller.text.trim().split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(current.isNotEmpty ? current.first : '') ?? 9,
      minute: int.tryParse(current.length > 1 ? current[1] : '') ?? 0,
    );
    final selected = await AppPickerHelpers.pickTime(
      context,
      initialTime: initialTime,
    );
    if (selected == null) {
      return;
    }
    controller.text =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final session = AppSessionScope.of(context);
    final activeChild = session.activeChild;
    if (activeChild == null) {
      AppFeedback.warning(context, 'Pilih data anak terlebih dahulu.');
      return;
    }

    final reminderTimes = _reminderTimeControllers
        .map((item) => item.text.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    final scheduledAt = _isMedicine ? null : _buildScheduledAt();
    final repeatStartDate = _isMedicine
        ? _parseLocalizedDate(_repeatStartDateController.text)
        : null;
    final repeatEndDate = _isMedicine
        ? _parseLocalizedDate(_repeatEndDateController.text)
        : null;
    if (_isMedicine && reminderTimes.toSet().length != reminderTimes.length) {
      AppFeedback.warning(
        context,
        'Jam pengingat obat tidak boleh sama agar notifikasi tidak bentrok.',
      );
      return;
    }
    if (_isMedicine && (repeatStartDate == null || repeatEndDate == null)) {
      AppFeedback.warning(
        context,
        'Pilih tanggal mulai dan selesai agar jadwal obat berulang sesuai periode yang diinginkan.',
      );
      return;
    }
    if (_isMedicine && repeatEndDate!.isBefore(repeatStartDate!)) {
      AppFeedback.warning(
        context,
        'Tanggal selesai jadwal obat tidak boleh lebih awal dari tanggal mulai.',
      );
      return;
    }
    if (_isMedicine &&
        repeatEndDate!.difference(repeatStartDate!).inDays >=
            _maxMedicineScheduleSpanDays) {
      AppFeedback.warning(
        context,
        'Periode jadwal obat maksimal 90 hari agar pengingat tetap stabil.',
      );
      return;
    }
    if (scheduledAt != null &&
        !scheduledAt.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      AppFeedback.warning(
        context,
        'Pilih jadwal kontrol minimal 1 menit ke depan agar notifikasi bisa dijadwalkan dengan benar.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final schedule = _isMedicine
        ? CareSchedule(
            id:
                widget.schedule?.id ??
                'care-schedule-${DateTime.now().microsecondsSinceEpoch}',
            childId: activeChild.id,
            typeKey: CareScheduleTypeCatalog.medicine,
            medicineName: _medicineNameController.text.trim(),
            brandName: _brandNameController.text.trim(),
            dosage: _dosageController.text.trim(),
            timesPerDay: _timesPerDay,
            reminderTimes: reminderTimes,
            repeatStartDateIso: repeatStartDate!.toIso8601String(),
            repeatEndDateIso: repeatEndDate!.toIso8601String(),
            notes: _notesController.text.trim(),
          )
        : CareSchedule(
            id:
                widget.schedule?.id ??
                'care-schedule-${DateTime.now().microsecondsSinceEpoch}',
            childId: activeChild.id,
            typeKey: CareScheduleTypeCatalog.checkup,
            title: _titleController.text.trim(),
            scheduledAtIso: scheduledAt!.toIso8601String(),
            notes: _notesController.text.trim(),
          );

    if (!widget.persistOnSubmit) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });
      Navigator.pop(context, schedule);
      return;
    }

    final notificationService = DeviceNotificationService.instance;
    final permissionStatus = await notificationService
        .requestPermissionsIfNeeded();

    final error = await session.upsertCareSchedule(schedule);
    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _isSubmitting = false;
      });
      AppFeedback.error(context, error);
      return;
    }

    await DeviceNotificationService.instance.syncForUser(session.currentUser);

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });
    Navigator.pop(context, switch (permissionStatus) {
      DeviceNotificationPermissionStatus.granted =>
        _isEditing
            ? 'Jadwal berhasil diperbarui.'
            : 'Jadwal berhasil ditambahkan.',
      DeviceNotificationPermissionStatus.limited =>
        'Jadwal tersimpan. Pengingat tetap akan dijadwalkan, tetapi agar muncul lebih tepat waktu aktifkan pengingat jadwal untuk aplikasi ini di pengaturan perangkat.',
      DeviceNotificationPermissionStatus.denied =>
        'Jadwal tersimpan. Aktifkan notifikasi untuk aplikasi ini di pengaturan perangkat agar pengingat bisa muncul.',
      DeviceNotificationPermissionStatus.unavailable =>
        'Jadwal tersimpan. Jika pengingat belum aktif, tutup lalu buka ulang aplikasi, lalu aktifkan notifikasi dan pengingat jadwal di pengaturan perangkat.',
    });
  }

  DateTime _buildScheduledAt() {
    final date = _parseLocalizedDate(_dateController.text.trim())!;
    final timeParts = _timeController.text.trim().split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  DateTime? _parseLocalizedDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return _normalizeDate(DateFormat('d MMMM yyyy', 'id_ID').parse(trimmed));
    } catch (_) {
      return null;
    }
  }

  DateTime _normalizeDate(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  String _formatDate(DateTime value) {
    return DateFormat('d MMMM yyyy', 'id_ID').format(value);
  }

  DateTime _clampMedicineEndDate(DateTime value, DateTime startDate) {
    final maxEnd = _normalizeDate(
      startDate.add(const Duration(days: _maxMedicineScheduleSpanDays - 1)),
    );
    final normalized = _normalizeDate(value);
    if (normalized.isAfter(maxEnd)) {
      return maxEnd;
    }
    return normalized;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing
                    ? _isMedicine
                          ? 'Ubah Jadwal Obat'
                          : 'Ubah Jadwal Kontrol'
                    : _isMedicine
                    ? 'Tambah Jadwal Obat'
                    : 'Tambah Jadwal Kontrol',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              if (_isMedicine) ...[
                AppTextField(
                  label: 'Nama obat',
                  hintText: 'Contoh: Paracetamol',
                  controller: _medicineNameController,
                  isRequired: true,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Nama obat wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Merek dagang',
                  hintText: 'Contoh: Sanmol',
                  controller: _brandNameController,
                  isRequired: true,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Merek dagang wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Dosis',
                  hintText: 'Contoh: 5 ml',
                  controller: _dosageController,
                  isRequired: true,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Dosis wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                AppDropdownField<int>(
                  label: 'Frekuensi pemakaian per hari',
                  value: _timesPerDay,
                  isRequired: true,
                  items: List.generate(
                    6,
                    (index) => DropdownItem<int>(
                      value: index + 1,
                      child: Text('${index + 1} kali'),
                    ),
                  ),
                  onChanged: (value) {
                    if (value == null || value == _timesPerDay) {
                      return;
                    }
                    setState(() {
                      _timesPerDay = value;
                      _setReminderTimeControllerCount(value);
                    });
                  },
                  validator: (value) => value == null || value <= 0
                      ? 'Frekuensi pemakaian wajib dipilih.'
                      : null,
                ),
                const SizedBox(height: 14),
                ...List.generate(_reminderTimeControllers.length, (index) {
                  final controller = _reminderTimeControllers[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == _reminderTimeControllers.length - 1
                          ? 0
                          : 12,
                    ),
                    child: AppTextField(
                      label: 'Jam pengingat ${index + 1}',
                      hintText: '09:00',
                      controller: controller,
                      readOnly: true,
                      isRequired: true,
                      onTap: () => _pickTime(controller),
                      suffixIcon: const Icon(Icons.access_time_rounded),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Jam pengingat wajib dipilih.'
                          : null,
                    ),
                  );
                }),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Mulai',
                        hintText: 'Tanggal mulai',
                        controller: _repeatStartDateController,
                        readOnly: true,
                        isRequired: true,
                        onTap: _pickRepeatStartDate,
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Tanggal mulai wajib dipilih.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Selesai',
                        hintText: 'Tanggal selesai',
                        controller: _repeatEndDateController,
                        readOnly: true,
                        isRequired: true,
                        onTap: _pickRepeatEndDate,
                        suffixIcon: const Icon(Icons.event_available_outlined),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Tanggal selesai wajib dipilih.'
                            : null,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                AppTextField(
                  label: 'Judul kontrol',
                  hintText: 'Contoh: Kontrol rutin ke dokter anak',
                  controller: _titleController,
                  isRequired: true,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Judul kontrol wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Tanggal kontrol',
                  hintText: 'Pilih tanggal',
                  controller: _dateController,
                  readOnly: true,
                  isRequired: true,
                  onTap: _pickDate,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Tanggal kontrol wajib dipilih.'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Jam kontrol',
                  hintText: 'Pilih jam',
                  controller: _timeController,
                  readOnly: true,
                  isRequired: true,
                  onTap: () => _pickTime(_timeController),
                  suffixIcon: const Icon(Icons.access_time_rounded),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Jam kontrol wajib dipilih.'
                      : null,
                ),
              ],
              const SizedBox(height: 14),
              AppTextField(
                label: 'Catatan tambahan',
                hintText: 'Opsional',
                controller: _notesController,
                maxLines: 3,
                validator: (value) {
                  if ((value ?? '').trim().length > 250) {
                    return 'Catatan tambahan maksimal 250 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.persistOnSubmit
                      ? _isMedicine
                            ? 'Saat Anda menyimpan, aplikasi akan meminta izin notifikasi bila belum aktif. Izinkan notifikasi dan pengingat jadwal agar pengingat obat muncul tepat waktu selama periode yang dipilih. Jika jam hari ini sudah lewat, pengingat pertama akan mulai pada slot berikutnya yang masih tersisa.'
                            : 'Saat Anda menyimpan, aplikasi akan meminta izin notifikasi bila belum aktif. Izinkan notifikasi dan pengingat jadwal agar pengingat kontrol muncul tepat waktu.'
                      : _isMedicine
                      ? 'Jadwal obat ini akan ikut tersimpan saat Anda menekan tombol simpan catatan kejadian beserta periode pengingatnya.'
                      : 'Jadwal kontrol ini akan ikut tersimpan saat Anda menekan tombol simpan catatan kejadian.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: widget.persistOnSubmit
                    ? _isEditing
                          ? 'Simpan Perubahan'
                          : 'Simpan Jadwal'
                    : _isEditing
                    ? 'Pakai Perubahan Ini'
                    : 'Tambahkan ke Catatan',
                loadingLabel: widget.persistOnSubmit
                    ? 'Menyimpan jadwal...'
                    : 'Menyiapkan jadwal...',
                isLoading: _isSubmitting,
                backgroundColor: AppColors.primary,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
