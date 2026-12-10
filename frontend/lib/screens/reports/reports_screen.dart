import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Shared Reports & Analytics screen for Super Admin and Office dashboards.
class ReportsScreen extends StatefulWidget {
  final bool isSuperAdmin;
  final String officeName;

  const ReportsScreen({
    super.key,
    required this.isSuperAdmin,
    this.officeName = 'Headquarters (India)',
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedPeriod = 'This Month';

  void _simulateExport(String title) {
    if (widget.isSuperAdmin) {
      context.read<OfficeProvider>().logActivity(
            title: 'Report exported',
            subtitle: '$title ($_selectedPeriod)',
            actor: 'Super Admin',
            category: ActivityCategory.report,
          );
    } else {
      context
          .read<EmployeeProvider>()
          .logReportExport('$title ($_selectedPeriod)');
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Exported "$title" ($_selectedPeriod) locally'),
        backgroundColor: AppColors.successGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final officeProvider = context.watch<OfficeProvider>();
    final userProvider = context.watch<UserProvider>();
    final employeeProvider = context.watch<EmployeeProvider>();

    final breakdown = widget.isSuperAdmin
        ? [
            (label: 'Active Offices', value: 0.92, count: '${officeProvider.totalOfficesCount} nodes'),
            (label: 'User Adoption Rate', value: 0.86, count: '${userProvider.totalUsersCount} users'),
            (label: 'System Availability', value: 0.98, count: '98% uptime'),
            (label: 'Compliance Audits', value: 0.79, count: '94 / 120 done'),
          ]
        : [
            (label: 'Shift Attendance', value: 0.94, count: '94% on-time'),
            (label: 'Engineering Utilization', value: 0.88, count: '88% active'),
            (label: 'Operations Capacity', value: 0.82, count: '${employeeProvider.meetingsShiftsCount} shifts'),
            (label: 'Report Completion', value: 0.91, count: '${employeeProvider.reportsCount} filed'),
          ];

    final reports = widget.isSuperAdmin
        ? [
            (
              title: 'Multi-Office Operations Summary',
              desc: 'Consolidated activity across ${officeProvider.totalOfficesCount} offices',
              tag: 'Operations',
            ),
            (
              title: 'User Access & Role Audit',
              desc: '${Formatters.numberWithCommas(userProvider.totalUsersCount)} accounts reviewed across branches',
              tag: 'Security',
            ),
            (
              title: 'Platform Uptime & SLA Report',
              desc: '98% system uptime recorded for $_selectedPeriod',
              tag: 'Infrastructure',
            ),
          ]
        : [
            (
              title: '${widget.officeName} Workforce Report',
              desc: '${Formatters.numberWithCommas(employeeProvider.totalEmployeesCount)} employees across departments',
              tag: 'Workforce',
            ),
            (
              title: 'Meetings & Shift Coverage',
              desc: '${employeeProvider.meetingsShiftsCount} scheduled meetings and shifts tracked',
              tag: 'Scheduling',
            ),
            (
              title: 'Department Productivity Digest',
              desc: '${employeeProvider.reportsCount} office reports submitted in $_selectedPeriod',
              tag: 'Performance',
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isSuperAdmin
                      ? 'Organization Analytics & Reports'
                      : '${widget.officeName} Reports',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Text(
                  'Interactive local demo metrics and downloadable summaries',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  value: _selectedPeriod,
                  borderRadius: BorderRadius.circular(12),
                  items: const [
                    DropdownMenuItem(
                        value: 'This Week', child: Text('This Week')),
                    DropdownMenuItem(
                        value: 'This Month', child: Text('This Month')),
                    DropdownMenuItem(
                        value: 'This Quarter', child: Text('This Quarter')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPeriod = v);
                  },
                ),
                const SizedBox(width: 12),
                CustomButton(
                  label: 'Export All',
                  icon: Icons.download_rounded,
                  onPressed: () => _simulateExport('Full OMS Report Bundle'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Metric progress breakdown card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Performance Breakdown ($_selectedPeriod)',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ...breakdown.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item.label,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              item.count,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: item.value,
                            minHeight: 8,
                            backgroundColor: AppColors.lightBlue,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primaryBlue),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Available report cards
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: reports.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final rep = reports[index];
            return Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.summarize_rounded,
                        color: AppColors.primaryBlue),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rep.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rep.desc,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => _simulateExport(rep.title),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text('Export'),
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
