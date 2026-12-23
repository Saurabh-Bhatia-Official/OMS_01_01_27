import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 6: System Backup, Recovery & Uptime SLA UI.
class BackupSlaView extends StatefulWidget {
  const BackupSlaView({super.key});

  @override
  State<BackupSlaView> createState() => _BackupSlaViewState();
}

class _BackupSlaViewState extends State<BackupSlaView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadBackupSlaModule();
    });
  }

  void _openSlaConfigDialog() {
    final c = context.read<EnterpriseProvider>().slaConfig ?? {};
    final targetCtrl = TextEditingController(text: '${c['target_uptime_percent'] ?? 99.5}');
    final intervalCtrl = TextEditingController(text: '${c['check_interval_seconds'] ?? 300}');
    final bucketCtrl = TextEditingController(text: '${c['storage_bucket'] ?? ''}');
    final retentionCtrl = TextEditingController(text: '${c['retention_days'] ?? 30}');
    String provider = '${c['storage_provider'] ?? 'POSTGRES_SNAPSHOT'}';
    bool autoBackup = c['auto_backup_enabled'] != false;
    bool alertDown = c['alert_on_downtime'] != false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Backup Storage & SLA Configuration'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: targetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Target Uptime SLA (%)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: intervalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Health Check Interval (sec)'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: const ['POSTGRES_SNAPSHOT', 'S3', 'GCS', 'AZURE_BLOB'].contains(provider)
                        ? provider
                        : 'POSTGRES_SNAPSHOT',
                    decoration: const InputDecoration(labelText: 'Storage Provider'),
                    items: const [
                      DropdownMenuItem(value: 'POSTGRES_SNAPSHOT', child: Text('PostgreSQL Snapshot (Active)')),
                      DropdownMenuItem(value: 'S3', child: Text('Amazon S3 (External)')),
                      DropdownMenuItem(value: 'GCS', child: Text('Google Cloud Storage (External)')),
                      DropdownMenuItem(value: 'AZURE_BLOB', child: Text('Azure Blob (External)')),
                    ],
                    onChanged: (v) { if (v != null) setS(() => provider = v); },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: bucketCtrl, decoration: const InputDecoration(labelText: 'External Bucket Name (Optional)')),
                  const SizedBox(height: 8),
                  TextField(
                    controller: retentionCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Retention Days'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Automated Daily Backups'),
                    value: autoBackup,
                    onChanged: (v) => setS(() => autoBackup = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Alert on Downtime Events'),
                    value: alertDown,
                    onChanged: (v) => setS(() => alertDown = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.saveSlaConfig({
                  'targetUptimePercent': double.tryParse(targetCtrl.text.trim()) ?? 99.5,
                  'checkIntervalSeconds': int.tryParse(intervalCtrl.text.trim()) ?? 300,
                  'storageProvider': provider,
                  'storageBucket': bucketCtrl.text.trim(),
                  'retentionDays': int.tryParse(retentionCtrl.text.trim()) ?? 30,
                  'autoBackupEnabled': autoBackup,
                  'alertOnDowntime': alertDown,
                });
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'SLA configuration saved', ent.lastError);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      targetCtrl.dispose();
      intervalCtrl.dispose();
      bucketCtrl.dispose();
      retentionCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final sla = ent.slaReport;
    final cfg = ent.slaConfig;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'System Health & Uptime SLA (30 Days)',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Run Health Check',
                icon: Icons.monitor_heart_outlined,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final ok = await ent.runUptimeCheck();
                  if (!context.mounted) return;
                  showEntSnack(context, ok, 'Health check recorded', ent.lastError);
                },
              ),
              CustomButton(
                label: 'SLA Config',
                icon: Icons.tune_rounded,
                onPressed: _openSlaConfigDialog,
              ),
            ],
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _stat('Uptime %', sla?['uptimePercent'] != null ? '${sla!['uptimePercent']}%' : 'N/A'),
              _stat('Target SLA', '${cfg?['target_uptime_percent'] ?? 99.5}%'),
              _stat('Total Checks', '${sla?['totalChecks'] ?? 0}'),
              _stat('Successful', '${sla?['successfulChecks'] ?? 0}'),
              _stat('Downtime Events', '${ent.downtimeEvents.length}'),
              _stat('Storage', '${cfg?['storage_provider'] ?? 'POSTGRES_SNAPSHOT'}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Database Backups & Recovery (${ent.backups.length})',
          subtitle: 'Snapshots are SHA-256 verified; restoration requires explicit admin confirmation',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Purge Expired',
                icon: Icons.cleaning_services_outlined,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final yes = await showConfirmDialog(
                    context,
                    title: 'Purge Expired Backups',
                    message: 'Delete backups older than the configured retention period?',
                    confirmLabel: 'Purge',
                  );
                  if (!yes || !context.mounted) return;
                  final days = (cfg?['retention_days'] as num?)?.toInt() ?? 30;
                  final ok = await ent.purgeOldBackups(days);
                  if (!context.mounted) return;
                  showEntSnack(context, ok, 'Retention policy applied', ent.lastError);
                },
              ),
              CustomButton(
                label: 'Create Backup',
                icon: Icons.backup_rounded,
                onPressed: () async {
                  final ok = await ent.createBackupSnapshot();
                  if (!context.mounted) return;
                  showEntSnack(context, ok, 'Manual backup snapshot created', ent.lastError);
                },
              ),
            ],
          ),
          child: ent.backups.isEmpty
              ? const Text('No backup snapshots found.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.backups.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final b = ent.backups[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_user_outlined, color: AppColors.primaryBlue),
                      title: Text('${b['backupName']} (${b['backupType']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${b['recordCount']} records • ${b['sizeBytes']} bytes • Retention: ${b['retentionDays']}d'),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () async {
                              final ok = await ent.verifyBackup('${b['id']}');
                              final valid = ent.lastBackupVerify?['integrityValid'] == true;
                              if (!context.mounted) return;
                              showEntSnack(
                                context,
                                ok && valid,
                                'SHA-256 Checksum Verified: VALID',
                                ent.lastError ?? 'Checksum mismatch!',
                              );
                            },
                            child: const Text('Verify'),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              final yes = await showConfirmDialog(
                                context,
                                title: 'Confirm Configuration Restore',
                                message:
                                    'Restore snapshot "${b['backupName']}"? This overwrites organization settings and is logged in the audit trail.',
                                confirmLabel: 'Confirm Restore',
                              );
                              if (!yes || !context.mounted) return;
                              final ok = await ent.restoreBackupConfirmed('${b['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Snapshot restored cleanly', ent.lastError);
                            },
                            child: const Text('Restore'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Downtime History (${ent.downtimeEvents.length})',
          child: ent.downtimeEvents.isEmpty
              ? const Text('Zero downtime events recorded.', style: TextStyle(color: AppColors.successGreen, fontWeight: FontWeight.w600))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.downtimeEvents.take(15).length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final d = ent.downtimeEvents[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${d['component']} — ${d['status']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${d['details'] ?? ''} • ${d['checked_at'] ?? ''}'),
                      trailing: StatusChip(label: '${d['status']}'),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.darkBlue)),
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
