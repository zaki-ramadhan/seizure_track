import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:intl/intl.dart';

import '../../models/care_schedule.dart';
import '../../models/incident_record.dart';
import '../../services/device_notification_service.dart';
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
import 'care_schedule_form_sheet.dart';
import 'incident_history_screen.dart';

class IncidentScreenArgs {
  const IncidentScreenArgs({this.record});

  final IncidentRecord? record;
}

class IncidentScreen extends StatefulWidget {
  const IncidentScreen({super.key});

  static const routeName = '/incident';

  @override
  State<IncidentScreen> createState() => _IncidentScreenState();
}

class _IncidentScreenState extends State<IncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _otherActionController = TextEditingController();
  final _notesController = TextEditingController();
  final _durationNotifier = ValueNotifier<String?>('1 - 3 menit');
  final _cacheService = LocalCacheService();
  final List<CareSchedule> _draftSchedules = [];
  final Set<String> _initialRelatedScheduleIds = {};
  bool _submitted = false;
  bool _isSubmitting = false;
  bool _didLoadInitialValues = false;
  int _historyBadgeVersion = 0;
  IncidentRecord? _editingRecord;

  final Set<String> selectedActions = {'Miringkan kepala', 'Longgarkan pakaian'};

  final List<String> actions = const [
    'Miringkan kepala',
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
  void initState() {
    super.initState();
    _resetCreateFormFields();
  }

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

  bool get _isEditing => _editingRecord != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitialValues) {
      return;
    }
    _didLoadInitialValues = true;
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    if (routeArgs is! IncidentScreenArgs || routeArgs.record == null) {
      return;
    }

    final record = routeArgs.record!;
    final session = AppSessionScope.of(context);
    final schedulesById = {
      for (final schedule in session.activeChildCareSchedules)
        schedule.id: schedule,
    };
    final restoredSchedules = record.relatedSchedules.isNotEmpty
        ? record.relatedSchedules
        : record.relatedScheduleIds
              .map((id) => schedulesById[id])
              .whereType<CareSchedule>()
              .toList(growable: false);

    _editingRecord = record;
    _dateController.text = record.date;
    _timeController.text = record.time;
    _temperatureController.text = record.temperature;
    _durationNotifier.value = record.duration;
    _notesController.text = record.notes;
    selectedActions.clear();
    for (final action in record.actions) {
      if (action.startsWith('Lainnya:')) {
        selectedActions.add('Lainnya');
        _otherActionController.text = action
            .replaceFirst('Lainnya:', '')
            .trim();
        continue;
      }
      selectedActions.add(action);
    }
    if (selectedActions.isEmpty) {
      selectedActions.addAll(const ['Miringkan kepala', 'Longgarkan pakaian']);
    }
    _draftSchedules
      ..clear()
      ..addAll(restoredSchedules);
    _initialRelatedScheduleIds
      ..clear()
      ..addAll(record.relatedScheduleIds)
      ..addAll(restoredSchedules.map((item) => item.id));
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
    final normalizedSchedules = _draftSchedules
        .map((item) => item.copyWith(childId: activeChild.id))
        .toList(growable: false);
    DeviceNotificationPermissionStatus? notificationPermissionStatus;

    try {
      if (normalizedSchedules.isNotEmpty) {
        notificationPermissionStatus = await DeviceNotificationService.instance
            .requestPermissionsIfNeeded();
      }
      if (normalizedSchedules.isNotEmpty) {
        final scheduleError = await session.upsertCareSchedules(
          normalizedSchedules,
        );
        if (scheduleError != null) {
          throw _IncidentSubmitException(scheduleError);
        }
      }
      final retainedScheduleIds = normalizedSchedules
          .map((item) => item.id)
          .where((item) => item.trim().isNotEmpty)
          .toSet();
      final removedScheduleIds = _initialRelatedScheduleIds
          .where((item) => !retainedScheduleIds.contains(item))
          .toList(growable: false);
      for (final scheduleId in removedScheduleIds) {
        final deleteError = await session.deleteCareSchedule(scheduleId);
        if (deleteError != null) {
          throw _IncidentSubmitException(deleteError);
        }
      }

      await _cacheService.saveIncidentRecord(
        IncidentRecord(
          id:
              _editingRecord?.id ??
              'incident-record-${DateTime.now().microsecondsSinceEpoch}',
          childId: activeChild.id,
          childName: activeChild.name,
          date: _dateController.text.trim(),
          time: _timeController.text.trim(),
          duration: _durationNotifier.value ?? '',
          temperature: _temperatureController.text.trim(),
          actions: actionItems,
          notes: _notesController.text.trim(),
          relatedScheduleIds: normalizedSchedules
              .map((item) => item.id)
              .where((item) => item.trim().isNotEmpty)
              .toList(growable: false),
          relatedSchedules: normalizedSchedules,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });
      AppFeedback.error(
        context,
        error is _IncidentSubmitException
            ? error.message
            : 'Catatan kejadian belum bisa disimpan. Coba lagi.',
      );
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });
    final successMessage = switch (notificationPermissionStatus) {
      DeviceNotificationPermissionStatus.limited =>
        'Catatan tersimpan. Pengingat jadwal tetap akan dijadwalkan, tetapi agar muncul lebih tepat waktu aktifkan pengingat jadwal untuk aplikasi ini di pengaturan perangkat.',
      DeviceNotificationPermissionStatus.denied =>
        'Catatan tersimpan. Aktifkan notifikasi untuk aplikasi ini di pengaturan perangkat agar pengingat jadwal bisa muncul.',
      DeviceNotificationPermissionStatus.unavailable =>
        'Catatan tersimpan. Jika pengingat jadwal belum aktif, tutup lalu buka ulang aplikasi, lalu aktifkan notifikasi dan pengingat jadwal di pengaturan perangkat.',
      _ =>
        _isEditing
            ? _draftSchedules.isEmpty
                  ? 'Catatan kejadian berhasil diperbarui.'
                  : 'Catatan kejadian dan jadwal terkait berhasil diperbarui.'
            : _draftSchedules.isEmpty
            ? 'Catatan kejadian berhasil disimpan.'
            : 'Catatan kejadian dan jadwal terkait berhasil disimpan.',
    };

    if (_isEditing) {
      Navigator.pop(context, successMessage);
      return;
    }

    setState(() {
      _historyBadgeVersion += 1;
    });
    AppFeedback.success(context, successMessage);

    setState(_resetCreateFormFields);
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

  void _resetCreateFormFields() {
    final now = DateTime.now();
    _dateController.text = DateFormat('d MMMM yyyy', 'id_ID').format(now);
    _timeController.text =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _temperatureController.clear();
    _otherActionController.clear();
    _notesController.clear();
    _durationNotifier.value = durationOptions[1];
    selectedActions
      ..clear()
      ..addAll(const ['Miringkan kepala', 'Longgarkan pakaian']);
    _draftSchedules.clear();
    _initialRelatedScheduleIds.clear();
    _submitted = false;
  }

  Future<void> _openScheduleDraftSheet(
    String typeKey, {
    CareSchedule? schedule,
  }) async {
    final result = await showCareScheduleDraftSheet(
      context,
      typeKey: typeKey,
      schedule: schedule,
    );
    if (!mounted || result == null) {
      return;
    }
    setState(() {
      final existingIndex = _draftSchedules.indexWhere(
        (item) => item.id == result.id,
      );
      if (existingIndex >= 0) {
        _draftSchedules[existingIndex] = result;
      } else {
        _draftSchedules.add(result);
      }
    });
    AppFeedback.success(
      context,
      schedule == null
          ? 'Jadwal ditambahkan ke draft catatan kejadian.'
          : 'Draft jadwal berhasil diperbarui.',
    );
  }

  void _removeDraftSchedule(String scheduleId) {
    setState(() {
      _draftSchedules.removeWhere((item) => item.id == scheduleId);
    });
    AppFeedback.success(context, 'Draft jadwal dihapus dari catatan ini.');
  }

  Future<void> _openIncidentHistory() async {
    await Navigator.pushNamed(context, IncidentHistoryScreen.routeName);
    if (!mounted) {
      return;
    }
    setState(() {
      _historyBadgeVersion += 1;
    });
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
        if (!_isEditing)
          _IncidentHistoryActionButton(
            childId: session.activeChildId,
            refreshVersion: _historyBadgeVersion,
            onTap: _openIncidentHistory,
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
                onChanged: _isEditing
                    ? null
                    : (value) async {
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
                        if (_draftSchedules.isNotEmpty) {
                          setState(() {
                            _draftSchedules.clear();
                            _initialRelatedScheduleIds.clear();
                          });
                        }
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
                label: _isEditing
                    ? 'Kembali ke Riwayat'
                    : 'Lihat Riwayat Catatan',
                icon: Icons.history_rounded,
                foregroundColor: AppColors.primary,
                borderColor: AppColors.primary.withValues(alpha: 0.18),
                backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                onPressed: () {
                  if (_isEditing) {
                    Navigator.pop(context);
                    return;
                  }
                  _openIncidentHistory();
                },
              ),
              const SizedBox(height: 16),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jadwal kontrol dan konsumsi obat',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tambahkan jadwal kontrol atau obat untuk ${session.activeChild!.name}. Untuk jadwal obat, Anda cukup isi jam harian sekali lalu tentukan periode pengingatnya.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Column(
                      children: [
                        AppSecondaryButton(
                          label: 'Tambah Jadwal Kontrol',
                          icon: Icons.calendar_month_outlined,
                          foregroundColor: AppColors.primary,
                          borderColor: AppColors.primary.withValues(
                            alpha: 0.18,
                          ),
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.04,
                          ),
                          onPressed: () => _openScheduleDraftSheet(
                            CareScheduleTypeCatalog.checkup,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppPrimaryButton(
                          label: 'Tambah Jadwal Obat',
                          icon: Icons.medication_liquid_outlined,
                          onPressed: () => _openScheduleDraftSheet(
                            CareScheduleTypeCatalog.medicine,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_draftSchedules.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Belum ada jadwal terkait pada catatan ini.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                        ),
                      )
                    else
                      ..._draftSchedules.map(
                        (schedule) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SchedulePreviewTile(
                            schedule: schedule,
                            onEdit: () => _openScheduleDraftSheet(
                              schedule.typeKey,
                              schedule: schedule,
                            ),
                            onDelete: () => _removeDraftSchedule(schedule.id),
                          ),
                        ),
                      ),
                  ],
                ),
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
              label: _isEditing ? 'Simpan Perubahan Catatan' : 'Simpan',
              loadingLabel: _isEditing
                  ? 'Menyimpan perubahan...'
                  : 'Menyimpan catatan...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _IncidentHistoryActionButton extends StatefulWidget {
  const _IncidentHistoryActionButton({
    required this.childId,
    required this.refreshVersion,
    required this.onTap,
  });

  final String? childId;
  final int refreshVersion;
  final Future<void> Function() onTap;

  @override
  State<_IncidentHistoryActionButton> createState() =>
      _IncidentHistoryActionButtonState();
}

class _IncidentHistoryActionButtonState
    extends State<_IncidentHistoryActionButton> {
  late Future<int> _unreadCountFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshUnreadCount();
  }

  @override
  void didUpdateWidget(covariant _IncidentHistoryActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId ||
        oldWidget.refreshVersion != widget.refreshVersion) {
      _refreshUnreadCount();
    }
  }

  void _refreshUnreadCount() {
    _unreadCountFuture = _loadUnreadCount();
  }

  Future<int> _loadUnreadCount() async {
    final childId = widget.childId;
    if (childId == null || childId.isEmpty) {
      return 0;
    }
    final records = await LocalCacheService().getIncidentRecordsByChildId(
      childId,
    );
    return LocalCacheService().getUnreadIncidentRecordCount(
      records.map((item) => item.id).toList(growable: false),
    );
  }

  Future<void> _handleTap() async {
    await widget.onTap();
    if (!mounted) {
      return;
    }
    setState(_refreshUnreadCount);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _unreadCountFuture,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return IconButton(
          onPressed: _handleTap,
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

class _SchedulePreviewTile extends StatelessWidget {
  const _SchedulePreviewTile({
    required this.schedule,
    required this.onEdit,
    required this.onDelete,
  });

  final CareSchedule schedule;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheduledAt = schedule.scheduledAt;
    final repeatPeriodLabel = _buildMedicinePeriodLabel(schedule);
    final detailLabel = schedule.isMedicine
        ? [
            '${schedule.timesPerDay} kali/hari',
            if (schedule.reminderTimes.isNotEmpty)
              schedule.reminderTimes.join(', '),
            ...?repeatPeriodLabel == null ? null : [repeatPeriodLabel],
          ].join(' • ')
        : scheduledAt == null
        ? 'Jadwal kontrol belum lengkap'
        : '${DateFormat('d MMM yyyy', 'id_ID').format(scheduledAt)} • ${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: schedule.isMedicine
                  ? AppColors.success.withValues(alpha: 0.12)
                  : AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              schedule.isMedicine
                  ? Icons.medication_liquid_outlined
                  : Icons.calendar_month_outlined,
              color: schedule.isMedicine
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule.displayPrimaryLabel,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  detailLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                onEdit();
                return;
              }
              onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'edit', child: Text('Ubah')),
              PopupMenuItem<String>(value: 'delete', child: Text('Hapus')),
            ],
          ),
        ],
      ),
    );
  }

  String? _buildMedicinePeriodLabel(CareSchedule schedule) {
    final startDate = schedule.repeatStartDate;
    final endDate = schedule.repeatEndDate;
    if (startDate == null || endDate == null) {
      return null;
    }
    final formatter = DateFormat('d MMM yyyy', 'id_ID');
    return '${formatter.format(startDate)} - ${formatter.format(endDate)}';
  }
}

class _IncidentSubmitException implements Exception {
  const _IncidentSubmitException(this.message);

  final String message;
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
