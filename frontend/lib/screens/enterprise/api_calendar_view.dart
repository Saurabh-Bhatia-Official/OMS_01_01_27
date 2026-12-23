import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 4: REST API Keys & Calendar Integrations UI.
class ApiCalendarView extends StatefulWidget {
  final String? officeId;

  const ApiCalendarView({super.key, this.officeId});

  @override
  State<ApiCalendarView> createState() => _ApiCalendarViewState();
}

class _ApiCalendarViewState extends State<ApiCalendarView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadApiCalendarModule();
    });
  }

  void _openCreateKeyDialog() {
    final nameCtrl = TextEditingController();
    final scopeCtrl = TextEditingController(text: 'READ');
    final rateCtrl = TextEditingController(text: '60');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate REST API Key'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Key Name')),
              const SizedBox(height: 10),
              TextField(controller: scopeCtrl, decoration: const InputDecoration(labelText: 'Scopes (READ / WRITE)')),
              const SizedBox(height: 10),
              TextField(
                controller: rateCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rate Limit (requests/min)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ent = context.read<EnterpriseProvider>();
              final ok = await ent.createApiKey(
                nameCtrl.text.trim(),
                scopeCtrl.text.trim(),
                int.tryParse(rateCtrl.text.trim()) ?? 60,
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              if (ok && ent.lastCreatedRawApiKey != null) {
                showDialog<void>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text('Copy Your API Key (Shown Once)'),
                    content: SelectableText(ent.lastCreatedRawApiKey!),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: ent.lastCreatedRawApiKey!));
                          Navigator.of(d).pop();
                        },
                        child: const Text('Copy & Close'),
                      ),
                    ],
                  ),
                );
              } else {
                showEntSnack(context, ok, 'API key created', ent.lastError);
              }
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      scopeCtrl.dispose();
      rateCtrl.dispose();
    });
  }

  void _openCalendarDialog() {
    final calCtrl = TextEditingController();
    String provider = 'GOOGLE_CALENDAR';
    String dir = 'TWO_WAY';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Calendar Integration'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: provider,
                  decoration: const InputDecoration(labelText: 'Provider'),
                  items: const [
                    DropdownMenuItem(value: 'GOOGLE_CALENDAR', child: Text('Google Calendar')),
                    DropdownMenuItem(value: 'OUTLOOK_CALENDAR', child: Text('Microsoft Outlook')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => provider = v); },
                ),
                const SizedBox(height: 10),
                TextField(controller: calCtrl, decoration: const InputDecoration(labelText: 'Calendar ID')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: dir,
                  decoration: const InputDecoration(labelText: 'Sync Direction'),
                  items: const [
                    DropdownMenuItem(value: 'TWO_WAY', child: Text('Two-Way')),
                    DropdownMenuItem(value: 'PUSH_ONLY', child: Text('Push Only')),
                    DropdownMenuItem(value: 'PULL_ONLY', child: Text('Pull Only')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => dir = v); },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.saveCalendarIntegration(
                  officeId: widget.officeId,
                  provider: provider,
                  calendarId: calCtrl.text.trim(),
                  syncDirection: dir,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Calendar integration saved (awaiting OAuth creds)', ent.lastError);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() => calCtrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final usage = ent.apiUsageSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'API key management & .ics calendar feed export are fully active. Google Calendar and Microsoft Outlook live OAuth synchronization '
              'is PENDING EXTERNAL CONFIGURATION until OAuth 2.0 client credentials are supplied.',
        ),
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'REST API Keys (${ent.apiKeys.length})',
          subtitle: usage != null
              ? 'Total logged requests: ${usage['total_requests']} • Errors: ${usage['error_count']} • Active keys: ${usage['activeKeys']}'
              : null,
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadApiCalendarModule(),
              ),
              CustomButton(
                label: 'Generate Key',
                icon: Icons.vpn_key_rounded,
                onPressed: _openCreateKeyDialog,
              ),
            ],
          ),
          child: ent.apiKeys.isEmpty
              ? const Text('No API keys issued yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.apiKeys.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final k = ent.apiKeys[i];
                    final active = k['is_active'] == true;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${k['name']} (${k['key_prefix']}...)',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Scopes: ${k['scopes']} • Limit: ${k['rate_limit_per_min'] ?? 60}/min • Usage: ${k['usage_count'] ?? 0}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: active ? 'Active' : 'Revoked'),
                          if (active)
                            OutlinedButton(
                              onPressed: () async {
                                final ok = await ent.revokeApiKey('${k['id']}');
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'API key revoked', ent.lastError);
                              },
                              child: const Text('Revoke'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Calendar Integrations (${ent.calendarIntegrations.length})',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Preview .ics Feed',
                icon: Icons.calendar_today_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final ics = await ent.fetchIcsExport(officeId: widget.officeId);
                  if (!context.mounted) return;
                  if (ics == null) {
                    showEntSnack(context, false, '', ent.lastError);
                    return;
                  }
                  showDialog<void>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Live iCalendar (.ics) Export'),
                      content: SizedBox(
                        width: 520,
                        child: SingleChildScrollView(child: SelectableText(ics)),
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(d).pop(), child: const Text('Close')),
                      ],
                    ),
                  );
                },
              ),
              CustomButton(
                label: 'Add Provider',
                icon: Icons.add_link_rounded,
                onPressed: _openCalendarDialog,
              ),
            ],
          ),
          child: ent.calendarIntegrations.isEmpty
              ? const Text('No external calendars configured.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.calendarIntegrations.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = ent.calendarIntegrations[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${c['provider']} (${c['sync_direction']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Calendar: ${c['calendar_id'] ?? 'Primary'} • ${c['last_error'] ?? ''}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${c['sync_status']}'),
                          OutlinedButton(
                            onPressed: () async {
                              final ok = await ent.syncCalendar('${c['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Sync status updated', ent.lastError);
                            },
                            child: const Text('Sync'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                            onPressed: () async {
                              final ok = await ent.deleteCalendar('${c['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Integration removed', ent.lastError);
                            },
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
