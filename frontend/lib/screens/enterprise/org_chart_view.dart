import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:provider/provider.dart';

/// Module 21: Org Chart & Hierarchy Visualizer UI.
class OrgChartView extends StatefulWidget {
  final String? officeId;

  const OrgChartView({super.key, this.officeId});

  @override
  State<OrgChartView> createState() => _OrgChartViewState();
}

class _OrgChartViewState extends State<OrgChartView> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context
          .read<AnalyticsGovernanceProvider>()
          .loadOrgChart(officeId: widget.officeId);
    });
  }

  Widget _buildNode(Map<String, dynamic> node, int depth) {
    final name = '${node['fullName'] ?? ''}';
    final desig = '${node['designation'] ?? ''}';
    final dept = '${node['department'] ?? ''}';
    final reports = (node['directReports'] as List?) ?? [];
    final q = _search.trim().toLowerCase();
    final matches = q.isEmpty ||
        name.toLowerCase().contains(q) ||
        dept.toLowerCase().contains(q) ||
        desig.toLowerCase().contains(q);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (matches)
          Container(
            margin: EdgeInsets.only(left: depth * 22.0, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: depth == 0 ? AppColors.lightBlue : AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primaryBlue,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppColors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$name (${node['employeeCode'] ?? ''})',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('$desig • $dept',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                if (reports.isNotEmpty)
                  StatusChip(label: '${reports.length} reports'),
              ],
            ),
          ),
        ...reports
            .whereType<Map>()
            .map((r) => _buildNode(Map<String, dynamic>.from(r), depth + 1)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    final chart = p.orgChart;
    final hierarchy = (chart?['hierarchy'] as List?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Organization Chart & Reporting Hierarchy',
          subtitle:
              'Total Employees: ${chart?['totalEmployees'] ?? 0} • Interactive department & reporting tree',
          trailing: SizedBox(
            width: 240,
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search name or department...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          child: hierarchy.isEmpty
              ? const Text('No organization hierarchy data found.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: hierarchy
                      .whereType<Map>()
                      .map((n) => _buildNode(Map<String, dynamic>.from(n), 0))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
