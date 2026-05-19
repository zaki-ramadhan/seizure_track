import 'package:flutter/material.dart';

import '../../models/incident_record.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../account/manage_children_screen.dart';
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
    return _cacheService.getIncidentRecordsByChildId(activeChildId);
  }

  void _reload() {
    setState(() {
      _recordsFuture = _loadRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);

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

          if (records.isEmpty) {
            return Center(
              child: AppEmptyState(
                message:
                    'Belum ada catatan kejadian untuk ${session.activeChild!.name}.',
                actionLabel: 'Buat Catatan Baru',
                onAction: () {
                  Navigator.pushReplacementNamed(context, IncidentScreen.routeName);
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
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.activeChild!.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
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
                ),
                const SizedBox(height: 18),
                ...records.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _IncidentHistoryCard(record: record),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _IncidentHistoryCard extends StatelessWidget {
  const _IncidentHistoryCard({required this.record});

  final IncidentRecord record;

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
              StatusChip(
                label: record.time,
                color: AppColors.primary,
              ),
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
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                      ),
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
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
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
