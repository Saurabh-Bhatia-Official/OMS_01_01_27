import 'package:flutter/material.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:provider/provider.dart';

/// Module 28: Audit Trail & Compliance Centre UI.
class AuditComplianceView extends StatefulWidget {
  const AuditComplianceView({super.key});

  @override
  State<AuditComplianceView> createState() => _AuditComplianceViewState();
}

class _AuditComplianceViewState extends State<AuditComplianceView> {
  String _severity = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    await context.read<AnalyticsGovernanceProvider>().loadAuditCompliance(
          severity: _severity == 'All' ? null : _severity,
        );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    final sum = p.complianceSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (sum != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: sum.entries
                  .where((e) => e.value is num || e.value is String)
                  .map((e) => MetricTile(
                        label: e.key.replaceAll('_', ' ').toUpperCase(),
                        value: '${e.value}',
                        icon: Icons.verified_user_outlined,
                      ))
                  .toList(),
            ),
          ),
        EnterpriseCard(
          title: 'Audit Trail & Compliance Logs',
          subtitle:
              'User activity, security events, approvals & data modification history',
          trailing: DropdownButton<String>(
            value: _severity,
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All Severities')),
              DropdownMenuItem(value: 'INFO', child: Text('INFO')),
              DropdownMenuItem(value: 'WARNING', child: Text('WARNING')),
              DropdownMenuItem(value: 'CRITICAL', child: Text('CRITICAL')),
            ],
            onChanged: (v) {
              setState(() => _severity = v ?? 'All');
              _load();
            },
          ),
          child: p.auditLogs.isEmpty
              ? const Text('No audit logs found.')
              : Column(
                  children: p.auditLogs
                      .map((log) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${log['module']} • ${log['action']} (${log['actor_username'] ?? log['actorUsername'] ?? '-'})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                '${log['description'] ?? ''} • ${log['created_at'] ?? log['createdAt'] ?? ''}'),
                            trailing: StatusChip(
                                label: '${log['severity'] ?? 'INFO'}'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
