import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:provider/provider.dart';

class SpecializedPartialModulesScreen extends StatefulWidget {
  const SpecializedPartialModulesScreen({super.key});

  @override
  State<SpecializedPartialModulesScreen> createState() =>
      _SpecializedPartialModulesScreenState();
}

class _SpecializedPartialModulesScreenState
    extends State<SpecializedPartialModulesScreen> {
  static const modules = {
    'leave-policies': 'Advanced Leave Policies & Accruals',
    'notification-rules': 'Automated Multi-Channel Alerts',
    'integrations': 'REST API & Calendar Integrations',
    'analytics': 'Advanced Workforce Analytics',
    'sessions': 'Active Login Sessions',
    'push-devices': 'Mobile Push Devices',
  };

  String selected = 'leave-policies';
  List<Map<String, dynamic>> records = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() => loading = true);
    final ops = context.read<OfficeOpsProvider>();
    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    final data = await ops.loadSpecializedRecords(
      selected,
      officeId: officeId,
      userId: null,
    );
    if (!mounted) return;
    setState(() {
      records = data;
      loading = false;
    });
  }

  Map<String, dynamic> defaultBody() {
    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    switch (selected) {
      case 'leave-policies':
        return {
          'office_id': officeId,
          'leave_type': 'Earned',
          'annual_quota': 15,
          'monthly_accrual': 1.25,
          'carry_forward_limit': 5,
          'encashable': true,
          'sandwich_rule': false,
          'unpaid': false,
          'active': true,
        };
      case 'notification-rules':
        return {
          'office_id': officeId,
          'name': 'Pending approval reminder',
          'event_type': 'APPROVAL_PENDING',
          'channels': 'IN_APP,EMAIL',
          'role_scope': 'MANAGER',
          'enabled': true,
          'template': 'You have a pending approval.',
        };
      case 'integrations':
        return {
          'office_id': officeId,
          'provider': 'GOOGLE_WORKSPACE',
          'enabled': false,
          'config_json': '{}',
          'sync_status': 'NOT_CONFIGURED',
        };
      case 'analytics':
        return {
          'office_id': officeId,
          'period_start': DateTime.now().toIso8601String().substring(0, 10),
          'period_end': DateTime.now().toIso8601String().substring(0, 10),
          'metric_key': 'ATTENDANCE_RATE',
          'metric_value': 0,
          'department': 'All',
          'metadata': '{}',
        };
      case 'sessions':
        return {
          'user_id': context.read<OfficeOpsProvider>().moduleRecords.isEmpty
              ? null
              : null,
          'ip_address': '',
          'user_agent': 'OMS client',
          'active': true,
        };
      case 'push-devices':
        return {
          'user_id': null,
          'platform': 'ANDROID',
          'device_token': '',
          'enabled': true,
        };
      default:
        return {};
    }
  }

  Future<void> addRecord() async {
    final body = defaultBody();
    final ops = context.read<OfficeOpsProvider>();
    final created = await ops.createSpecializedRecord(selected, body);
    if (!mounted) return;
    if (created != null) {
      await load();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(created != null
            ? 'Record created'
            : (ops.lastError ?? 'Failed to create record')),
        backgroundColor:
            created != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 420,
              child: DropdownButtonFormField<String>(
                value: selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Specialized Module',
                  border: OutlineInputBorder(),
                ),
                items: modules.entries
                    .map((entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selected = value);
                  load();
                },
              ),
            ),
            ElevatedButton.icon(
              onPressed: (selected == 'sessions') ? null : addRecord,
              icon: const Icon(Icons.add),
              label: const Text('Add Configuration'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (loading)
          const LinearProgressIndicator()
        else if (records.isEmpty)
          const Text('No records configured.')
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final record = records[index];
              final id = record['id']?.toString() ?? '';
              final title = record['name'] ??
                  record['leave_type'] ??
                  record['provider'] ??
                  record['metric_key'] ??
                  record['ip_address'] ??
                  record['device_token'] ??
                  id;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title.toString(),
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                            record.entries
                                .where((entry) => entry.key != 'id')
                                .map((entry) =>
                                    '${entry.key}: ${entry.value}')
                                .join('\n'),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (selected == 'sessions')
                      IconButton(
                        tooltip: 'Revoke session',
                        onPressed: () async {
                          await ops.revokeSession(id);
                          await load();
                        },
                        icon: const Icon(Icons.logout,
                            color: AppColors.dangerRed),
                      )
                    else
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          await ops.deleteSpecializedRecord(selected, id);
                          await load();
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.dangerRed),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
