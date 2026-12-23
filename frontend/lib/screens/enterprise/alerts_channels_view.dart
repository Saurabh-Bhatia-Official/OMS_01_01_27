import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 3: Automated Multi-Channel Alerts UI.
class AlertsChannelsView extends StatefulWidget {
  const AlertsChannelsView({super.key});

  @override
  State<AlertsChannelsView> createState() => _AlertsChannelsViewState();
}

class _AlertsChannelsViewState extends State<AlertsChannelsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadAlertsModule();
    });
  }

  void _openCreateRuleDialog() {
    final nameCtrl = TextEditingController();
    final eventCtrl = TextEditingController(text: 'ATTENDANCE_LATE');
    final addrCtrl = TextEditingController();
    String channel = 'IN_APP';
    String role = 'OFFICE_ADMIN';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Alert Rule'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Rule Name')),
                const SizedBox(height: 10),
                TextField(controller: eventCtrl, decoration: const InputDecoration(labelText: 'Event Type (e.g. LEAVE_PENDING)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: channel,
                  decoration: const InputDecoration(labelText: 'Channel'),
                  items: const [
                    DropdownMenuItem(value: 'IN_APP', child: Text('In-App (Active)')),
                    DropdownMenuItem(value: 'EMAIL', child: Text('Email (External)')),
                    DropdownMenuItem(value: 'SMS', child: Text('SMS (External)')),
                    DropdownMenuItem(value: 'PUSH', child: Text('Push / FCM (External)')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => channel = v); },
                ),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Recipient Email / Phone (Optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.createAlertRule(
                  name: nameCtrl.text.trim(),
                  eventType: eventCtrl.text.trim(),
                  channel: channel,
                  recipientRole: role,
                  recipientAddress: addrCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Alert rule created', ent.lastError);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      eventCtrl.dispose();
      addrCtrl.dispose();
    });
  }

  void _openCreateTemplateDialog() {
    final nameCtrl = TextEditingController();
    final eventCtrl = TextEditingController(text: 'TASK_DUE');
    final subjCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String channel = 'IN_APP';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Notification Template'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Template Name')),
                const SizedBox(height: 8),
                TextField(controller: eventCtrl, decoration: const InputDecoration(labelText: 'Event Type')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: channel,
                  decoration: const InputDecoration(labelText: 'Channel'),
                  items: const [
                    DropdownMenuItem(value: 'IN_APP', child: Text('IN_APP')),
                    DropdownMenuItem(value: 'EMAIL', child: Text('EMAIL')),
                    DropdownMenuItem(value: 'SMS', child: Text('SMS')),
                    DropdownMenuItem(value: 'PUSH', child: Text('PUSH')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => channel = v); },
                ),
                const SizedBox(height: 8),
                TextField(controller: subjCtrl, decoration: const InputDecoration(labelText: 'Subject Template')),
                const SizedBox(height: 8),
                TextField(controller: bodyCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Body Template')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || subjCtrl.text.trim().isEmpty) return;
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.createAlertTemplate(
                  name: nameCtrl.text.trim(),
                  eventType: eventCtrl.text.trim(),
                  channel: channel,
                  subjectTemplate: subjCtrl.text.trim(),
                  bodyTemplate: bodyCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Template saved', ent.lastError);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      eventCtrl.dispose();
      subjCtrl.dispose();
      bodyCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'Channel Provider Status',
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            children: ent.alertProviders.map((p) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${p['channel']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        StatusChip(label: '${p['status']}'),
                      ],
                    ),
                    if ((p['requiredEnv'] as List? ?? []).isNotEmpty)
                      Text('Env: ${(p['requiredEnv'] as List).join(', ')}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Alert Rules (${ent.alertRules.length})',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadAlertsModule(),
              ),
              CustomButton(
                label: 'New Rule',
                icon: Icons.add_alert_rounded,
                onPressed: _openCreateRuleDialog,
              ),
            ],
          ),
          child: ent.alertRules.isEmpty
              ? const Text('No alert rules configured.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.alertRules.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = ent.alertRules[i];
                    final enabled = r['is_enabled'] == true;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${r['name']} (${r['channel']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Event: ${r['event_type']} • Target: ${r['recipient_address'] ?? r['recipient_role'] ?? 'ALL'}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Switch(
                            value: enabled,
                            onChanged: (v) async {
                              final ok = await ent.toggleAlertRule('${r['id']}', v);
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Rule updated', ent.lastError);
                            },
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              final ok = await ent.triggerAlertRule(
                                '${r['id']}',
                                '${r['name']}',
                                'Triggered event ${r['event_type']}',
                              );
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Alert dispatched (check delivery log)', ent.lastError);
                            },
                            child: const Text('Trigger'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                            onPressed: () async {
                              final ok = await ent.deleteAlertRule('${r['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Rule deleted', ent.lastError);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Notification Templates (${ent.alertTemplates.length})',
          trailing: CustomButton(
            label: 'New Template',
            icon: Icons.article_outlined,
            onPressed: _openCreateTemplateDialog,
          ),
          child: ent.alertTemplates.isEmpty
              ? const Text('No templates saved yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.alertTemplates.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final t = ent.alertTemplates[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${t['name']} (${t['channel']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${t['subject_template']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                        onPressed: () async {
                          final ok = await ent.deleteAlertTemplate('${t['id']}');
                          if (!context.mounted) return;
                          showEntSnack(context, ok, 'Template deleted', ent.lastError);
                        },
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Delivery Logs & Retry (${ent.alertLogs.length})',
          child: ent.alertLogs.isEmpty
              ? const Text('No alerts dispatched yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.alertLogs.take(20).length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final l = ent.alertLogs[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${l['subject']} (${l['channel']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Retries: ${l['retry_count'] ?? 0} • ${l['error_message'] ?? 'Delivered'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${l['delivery_status']}'),
                          if ('${l['delivery_status']}' != 'SENT')
                            OutlinedButton(
                              onPressed: () async {
                                final ok = await ent.retryAlertLog('${l['id']}');
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'Retry executed', ent.lastError);
                              },
                              child: const Text('Retry'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
