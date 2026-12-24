import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Module 31: Mobile App & Offline Check-In Sync UI.
class OfflineSyncView extends StatefulWidget {
  final String? officeId;

  const OfflineSyncView({super.key, this.officeId});

  @override
  State<OfflineSyncView> createState() => _OfflineSyncViewState();
}

class _OfflineSyncViewState extends State<OfflineSyncView> {
  static const _queueKey = 'oms_offline_punch_queue';
  List<Map<String, dynamic>> _queuedPunches = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String get _officeId =>
      widget.officeId ??
      context.read<OfficeProvider>().selectedOffice?.id ??
      'off-1';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_queueKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _queuedPunches = decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    if (!mounted) return;
    setState(() {});
    await context.read<AnalyticsGovernanceProvider>().loadOfflineSyncHistory();
  }

  Future<void> _queueOfflinePunch(String type) async {
    final punch = {
      'clientEventId': 'off-${DateTime.now().millisecondsSinceEpoch}',
      'officeId': _officeId,
      'punchType': type,
      'workDate': DateTime.now().toIso8601String().substring(0, 10),
      'punchTime': DateTime.now().toUtc().toIso8601String(),
      'latitude': 12.9716,
      'longitude': 77.5946,
    };
    _queuedPunches.add(punch);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(_queuedPunches));
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Queued offline $type locally'),
      backgroundColor: AppColors.primaryBlue,
    ));
  }

  Future<void> _syncNow() async {
    if (_queuedPunches.isEmpty) return;
    final p = context.read<AnalyticsGovernanceProvider>();
    final ok = await p.syncOfflinePunches(_queuedPunches);
    if (!mounted) return;
    if (ok) {
      _queuedPunches.clear();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_queueKey);
      await p.loadOfflineSyncHistory();
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Offline punches synchronized!'
          : (p.lastError ?? 'Sync failed — queued for retry')),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Offline Attendance Queue & Sync',
          subtitle:
              'Queue check-in/out punches offline and sync with duplicate prevention',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Queue Check-In',
                icon: Icons.login_rounded,
                onPressed: () => _queueOfflinePunch('CHECK_IN'),
              ),
              CustomButton(
                label: 'Queue Check-Out',
                icon: Icons.logout_rounded,
                onPressed: () => _queueOfflinePunch('CHECK_OUT'),
              ),
              OutlinedButton.icon(
                onPressed: _queuedPunches.isEmpty ? null : _syncNow,
                icon: const Icon(Icons.sync_rounded),
                label: Text('Sync Now (${_queuedPunches.length})'),
              ),
            ],
          ),
          child: _queuedPunches.isEmpty
              ? const Text('No pending offline punches in local queue.')
              : Column(
                  children: _queuedPunches
                      .map((q) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${q['punchType']} • ${q['workDate']} (${q['clientEventId']})'),
                            subtitle: Text('Queued at ${q['punchTime']}'),
                            trailing: const StatusChip(label: 'QUEUED'),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Synchronization History',
          subtitle: 'Server-verified offline sync logs',
          child: p.offlineSyncHistory.isEmpty
              ? const Text('No offline sync logs recorded yet.')
              : Column(
                  children: p.offlineSyncHistory
                      .map((h) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${h['client_event_id'] ?? h['clientEventId']} • ${h['punch_type'] ?? h['punchType']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Synced at: ${h['synced_at'] ?? h['syncedAt'] ?? '-'}'),
                            trailing: StatusChip(
                                label: '${h['sync_status'] ?? h['syncStatus'] ?? 'SYNCED'}'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
