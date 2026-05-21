import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/care_schedule.dart';
import '../../models/incident_record.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_dialogs.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../account/manage_children_screen.dart';
import 'care_schedule_form_sheet.dart';
import 'incident_screen.dart';

class IncidentHistoryScreen extends StatefulWidget {
  const IncidentHistoryScreen({super.key});

  static const routeName = '/incident/history';

  @override
  State<IncidentHistoryScreen> createState() => _IncidentHistoryScreenState();
}

class _IncidentHistoryScreenState extends State<IncidentHistoryScreen> {
  final _cacheService = LocalCacheService();
  late Future<List<IncidentRecord>> _recordsFuture;
  bool _didLoadInitial = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitial) {
      return;
    }
    _didLoadInitial = true;
    _recordsFuture = _loadRecords();
  }

  Future<List<IncidentRecord>> _loadRecords() async {
    final session = AppSessionScope.of(context);
    final activeChildId = session.activeChildId;
    if (activeChildId == null || activeChildId.isEmpty) {
      return const [];
    }
    final records = await _cacheService.getIncidentRecordsByChildId(
      activeChildId,
    );
    await _cacheService.markIncidentRecordIdsRead(
      records.map((item) => item.id).toList(growable: false),
    );
    return records;
  }

  void _reload() {
    setState(() {
      _recordsFuture = _loadRecords();
    });
  }

  Future<void> _openIncidentEdit(IncidentRecord record) async {
    final result = await Navigator.pushNamed(
      context,
      IncidentScreen.routeName,
      arguments: IncidentScreenArgs(record: record),
    );
    if (!mounted || result is! String || result.trim().isEmpty) {
      return;
    }
    _reload();
    AppFeedback.success(context, result);
  }

  Future<void> _deleteIncident(
    IncidentRecord record,
    List<CareSchedule> relatedSchedules,
  ) async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus catatan',
      message:
          'Hapus catatan kejadian ini beserta jadwal kontrol atau obat yang terkait?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final session = AppSessionScope.of(context);
    final scheduleIds = {
      ...record.relatedScheduleIds,
      ...relatedSchedules.map((item) => item.id),
    }.where((item) => item.trim().isNotEmpty);
    for (final scheduleId in scheduleIds) {
      final error = await session.deleteCareSchedule(scheduleId);
      if (!mounted) {
        return;
      }
      if (error != null) {
        AppFeedback.error(context, error);
        return;
      }
    }
    await _cacheService.deleteIncidentRecord(record.id);
    if (!mounted) {
      return;
    }
    _reload();
    AppFeedback.success(context, 'Catatan kejadian berhasil dihapus.');
  }

  Future<void> _openScheduleEditSheet(
    IncidentRecord record,
    List<CareSchedule> relatedSchedules,
    CareSchedule schedule,
  ) async {
    final message = await showCareScheduleFormSheet(
      context,
      typeKey: schedule.typeKey,
      schedule: schedule,
    );
    if (!mounted || message == null || message.isEmpty) {
      return;
    }
    final session = AppSessionScope.of(context);
    CareSchedule? updatedSchedule;
    for (final item in session.activeChildCareSchedules) {
      if (item.id == schedule.id) {
        updatedSchedule = item;
        break;
      }
    }
    if (updatedSchedule != null) {
      final nextScheduleValue = updatedSchedule;
      final nextSchedules = relatedSchedules
          .map(
            (item) =>
                item.id == nextScheduleValue.id ? nextScheduleValue : item,
          )
          .toList(growable: false);
      await _cacheService.saveIncidentRecord(
        record.copyWith(
          relatedScheduleIds: nextSchedules
              .map((item) => item.id)
              .where((item) => item.trim().isNotEmpty)
              .toList(growable: false),
          relatedSchedules: nextSchedules,
        ),
      );
      _reload();
    }
    if (!mounted) {
      return;
    }
    if (message.toLowerCase().contains('berhasil')) {
      AppFeedback.success(context, message);
      return;
    }
    AppFeedback.warning(context, message);
  }

  Future<void> _deleteSchedule(
    IncidentRecord record,
    List<CareSchedule> relatedSchedules,
    CareSchedule schedule,
  ) async {
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus jadwal',
      message: 'Hapus ${schedule.displayPrimaryLabel} dari jadwal anak aktif?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final session = AppSessionScope.of(context);
    final error = await session.deleteCareSchedule(schedule.id);
    if (!mounted) {
      return;
    }
    if (error != null) {
      AppFeedback.error(context, error);
      return;
    }
    final nextSchedules = relatedSchedules
        .where((item) => item.id != schedule.id)
        .toList(growable: false);
    await _cacheService.saveIncidentRecord(
      record.copyWith(
        relatedScheduleIds: nextSchedules
            .map((item) => item.id)
            .where((item) => item.trim().isNotEmpty)
            .toList(growable: false),
        relatedSchedules: nextSchedules,
      ),
    );
    _reload();
    if (!mounted) {
      return;
    }
    AppFeedback.success(context, 'Jadwal berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    final schedulesById = {
      for (final schedule in session.activeChildCareSchedules)
        schedule.id: schedule,
    };

    return AppShell(
      title: 'Riwayat Catatan',
      bottomTab: AppBottomTab.incident,
      fallbackRoute: IncidentScreen.routeName,
      child: FutureBuilder<List<IncidentRecord>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final records = snapshot.data ?? const [];

          if (session.activeChild == null) {
            return Center(
              child: AppEmptyState(
                message: 'Pilih atau tambahkan data anak terlebih dahulu.',
                actionLabel: 'Kelola Data Anak',
                onAction: () {
                  Navigator.pushNamed(context, ManageChildrenScreen.routeName);
                },
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  session.activeChild!.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '${records.length} catatan kejadian tersimpan untuk anak aktif.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                if (records.isEmpty)
                  AppEmptyState(
                    message:
                        'Belum ada catatan kejadian untuk ${session.activeChild!.name}.',
                  )
                else
                  ...records.map((record) {
                    final relatedSchedules = record.relatedSchedules.isNotEmpty
                        ? record.relatedSchedules
                        : record.relatedScheduleIds
                              .map((id) => schedulesById[id])
                              .whereType<CareSchedule>()
                              .toList(growable: false);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _IncidentHistoryCard(
                        record: record,
                        relatedSchedules: relatedSchedules,
                        onEditIncident: () => _openIncidentEdit(record),
                        onDeleteIncident: () =>
                            _deleteIncident(record, relatedSchedules),
                        onEditSchedule: (schedule) => _openScheduleEditSheet(
                          record,
                          relatedSchedules,
                          schedule,
                        ),
                        onDeleteSchedule: (schedule) =>
                            _deleteSchedule(record, relatedSchedules, schedule),
                      ),
                    );
                  }),
                const SizedBox(height: 8),
                AppSecondaryButton(
                  label: 'Buat Catatan Baru',
                  icon: Icons.add_rounded,
                  foregroundColor: AppColors.primary,
                  borderColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                  onPressed: () {
                    Navigator.pushReplacementNamed(
                      context,
                      IncidentScreen.routeName,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CareScheduleHistoryCard extends StatelessWidget {
  const _CareScheduleHistoryCard({
    required this.schedule,
    required this.onEdit,
    required this.onDelete,
    this.compact = false,
  });

  final CareSchedule schedule;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheduledAt = schedule.scheduledAt;
    final repeatPeriodLabel = _buildMedicinePeriodLabel(schedule);
    final detailText = schedule.isMedicine
        ? [
            if (schedule.displayBrandName.isNotEmpty) schedule.displayBrandName,
            if (schedule.dosage.trim().isNotEmpty) schedule.dosage.trim(),
            [
              if (schedule.timesPerDay > 0) '${schedule.timesPerDay} kali/hari',
              if (schedule.reminderTimes.isNotEmpty)
                schedule.reminderTimes.join(', '),
              ...?repeatPeriodLabel == null ? null : [repeatPeriodLabel],
            ].join(' • '),
          ].join('\n')
        : scheduledAt == null
        ? 'Jadwal kontrol belum lengkap'
        : '${DateFormat('d MMMM yyyy', 'id_ID').format(scheduledAt)} • ${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';

    if (compact) {
      final compactFacts = schedule.isMedicine
          ? <String>[
              if (schedule.displayBrandName.isNotEmpty)
                'Merek ${schedule.displayBrandName}',
              if (schedule.dosage.trim().isNotEmpty) schedule.dosage.trim(),
              if (schedule.timesPerDay > 0) '${schedule.timesPerDay} kali/hari',
              if (schedule.reminderTimes.isNotEmpty)
                schedule.reminderTimes.join(', '),
              ...?repeatPeriodLabel == null ? null : [repeatPeriodLabel],
            ]
          : <String>[
              if (scheduledAt != null)
                DateFormat('d MMM yyyy', 'id_ID').format(scheduledAt),
              if (scheduledAt != null)
                '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}',
              if (scheduledAt == null) 'Waktu belum lengkap',
            ];

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color:
                        (schedule.isMedicine
                                ? AppColors.success
                                : AppColors.warning)
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    schedule.isMedicine
                        ? Icons.medication_liquid_outlined
                        : Icons.calendar_month_outlined,
                    color: schedule.isMedicine
                        ? AppColors.success
                        : AppColors.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.displayPrimaryLabel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        schedule.isMedicine ? 'Jadwal obat' : 'Jadwal kontrol',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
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
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Text('Hapus'),
                    ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (compactFacts.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: compactFacts
                    .where((item) => item.trim().isNotEmpty)
                    .map((item) => _ScheduleFactChip(label: item))
                    .toList(growable: false),
              ),
            ],
            if (schedule.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                schedule.displayNotes,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                schedule.displayPrimaryLabel,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            StatusChip(
              label: schedule.isMedicine ? 'Obat' : 'Kontrol',
              color: schedule.isMedicine
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ],
        ),
        SizedBox(height: compact ? 8 : 10),
        Text(
          detailText,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        if (schedule.notes.trim().isNotEmpty) ...[
          SizedBox(height: compact ? 8 : 10),
          Text(
            schedule.displayNotes,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ],
        SizedBox(height: compact ? 12 : 14),
        Row(
          children: [
            Expanded(
              child: AppSecondaryButton(
                label: 'Ubah',
                icon: Icons.edit_outlined,
                foregroundColor: AppColors.primary,
                borderColor: AppColors.primary.withValues(alpha: 0.18),
                backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                onPressed: onEdit,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppSecondaryButton(
                label: 'Hapus',
                icon: Icons.delete_outline_rounded,
                foregroundColor: AppColors.danger,
                borderColor: AppColors.danger.withValues(alpha: 0.25),
                onPressed: onDelete,
              ),
            ),
          ],
        ),
      ],
    );
    return SectionCard(child: content);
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

class _ScheduleFactChip extends StatelessWidget {
  const _ScheduleFactChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.10),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _IncidentHistoryCard extends StatelessWidget {
  const _IncidentHistoryCard({
    required this.record,
    required this.relatedSchedules,
    required this.onEditIncident,
    required this.onDeleteIncident,
    required this.onEditSchedule,
    required this.onDeleteSchedule,
  });

  final IncidentRecord record;
  final List<CareSchedule> relatedSchedules;
  final VoidCallback onEditIncident;
  final VoidCallback onDeleteIncident;
  final Future<void> Function(CareSchedule schedule) onEditSchedule;
  final Future<void> Function(CareSchedule schedule) onDeleteSchedule;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.date,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusChip(label: record.time, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 14),
          _InfoLine(
            label: 'Durasi',
            value: record.duration,
            icon: Icons.timer_outlined,
          ),
          const SizedBox(height: 10),
          _InfoLine(
            label: 'Suhu tubuh',
            value: '${record.temperature} °C',
            icon: Icons.thermostat_rounded,
          ),
          if (relatedSchedules.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Jadwal terkait',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...relatedSchedules.map(
              (schedule) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CareScheduleHistoryCard(
                  schedule: schedule,
                  compact: true,
                  onEdit: () => onEditSchedule(schedule),
                  onDelete: () => onDeleteSchedule(schedule),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'Tindakan yang dilakukan',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...record.actions.map(
            (action) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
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
                      action,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (record.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Catatan tambahan',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              record.notes,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: 'Ubah Catatan',
                  icon: Icons.edit_outlined,
                  foregroundColor: AppColors.primary,
                  borderColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                  onPressed: onEditIncident,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppSecondaryButton(
                  label: 'Hapus Catatan',
                  icon: Icons.delete_outline_rounded,
                  foregroundColor: AppColors.danger,
                  borderColor: AppColors.danger.withValues(alpha: 0.25),
                  onPressed: onDeleteIncident,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(
          '$label:',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
