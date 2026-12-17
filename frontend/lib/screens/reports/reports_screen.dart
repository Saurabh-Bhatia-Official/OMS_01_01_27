import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 14: Standard Operational Reports with CSV & PDF Export, Punctuality & Leave Utilization.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReports());
  }

  Future<void> _loadReports() async {
    if (!mounted) return;
    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    await context.read<OfficeOpsProvider>().loadReports(
          superAdmin: widget.isSuperAdmin,
          period: _selectedPeriod,
          officeId: officeId,
        );
  }

  Future<void> _exportCsv(String title) async {
    final ops = context.read<OfficeOpsProvider>();
    final officeProvider = context.read<OfficeProvider>();
    final csv = await ops.exportCsvReport(
      title: title,
      period: _selectedPeriod,
      superAdmin: widget.isSuperAdmin,
    );
    if (!mounted) return;
    if (csv == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ops.lastError ?? 'Failed to export CSV report'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    await officeProvider.refreshActivities();
    if (!mounted) return;

    final lineCount = csv.trim().split('\n').length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Exported CSV "$title" ($_selectedPeriod) • $lineCount rows from Neon DB'),
        backgroundColor: AppColors.successGreen,
      ),
    );
  }

  Future<void> _exportPdf(String title) async {
    final ops = context.read<OfficeOpsProvider>();
    final officeProvider = context.read<OfficeProvider>();
    final pdfBytes = await ops.exportPdfReport(
      title: title,
      period: _selectedPeriod,
      superAdmin: widget.isSuperAdmin,
      officeId: officeProvider.selectedOffice?.id,
    );
    if (!mounted) return;
    if (pdfBytes == null || pdfBytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ops.lastError ?? 'Failed to export PDF report'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    await officeProvider.refreshActivities();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Generated PDF "$title" ($_selectedPeriod) • ${(pdfBytes.length / 1024).toStringAsFixed(1)} KB'),
        backgroundColor: AppColors.successGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final summary = ops.reportsSummary;
    final punctuality = ops.punctualityReport;
    final leaveUtil = ops.leaveUtilizationReport;
    final breakdown = summary?.breakdown ?? const [];
    final reports = summary?.availableReports ?? const [];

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
                  'Live Neon PostgreSQL metrics with CSV & PDF exports',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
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
                    if (v != null) {
                      setState(() => _selectedPeriod = v);
                      _loadReports();
                    }
                  },
                ),
                CustomButton(
                  label: 'Export CSV',
                  icon: Icons.download_rounded,
                  onPressed: () => _exportCsv('Full OMS Report Bundle'),
                ),
                CustomButton(
                  label: 'Export PDF',
                  icon: Icons.picture_as_pdf_rounded,
                  variant: CustomButtonVariant.outlined,
                  onPressed: () => _exportPdf('Full OMS Report Bundle'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (ops.isLoading && summary == null)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(36),
              child: CircularProgressIndicator(),
            ),
          )
        else ...[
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
                                item.countLabel,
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
                              value: item.progress,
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
          if (punctuality != null || leaveUtil != null)
            LayoutBuilder(
              builder: (context, constraints) {
                final sideBySide = constraints.maxWidth >= 780;
                final pCard = _PunctualitySummaryCard(report: punctuality);
                final lCard = _LeaveUtilizationCard(report: leaveUtil);
                if (sideBySide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (punctuality != null) Expanded(child: pCard),
                      if (punctuality != null && leaveUtil != null)
                        const SizedBox(width: 16),
                      if (leaveUtil != null) Expanded(child: lCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    if (punctuality != null) pCard,
                    if (punctuality != null && leaveUtil != null)
                      const SizedBox(height: 16),
                    if (leaveUtil != null) lCard,
                  ],
                );
              },
            ),
          const SizedBox(height: 18),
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
                            rep.description,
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
                      onPressed: () => _exportCsv(rep.title),
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      label: const Text('CSV'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _exportPdf(rep.title),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('PDF'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _PunctualitySummaryCard extends StatelessWidget {
  final dynamic report;
  const _PunctualitySummaryCard({required this.report});

  @override
  Widget build(BuildContext context) {
    if (report == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly Punctuality Summary',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            'Punctuality Rate: ${report.punctualityRate}% (${report.totalPunches} punches)',
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.primaryBlue),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text('On Time: ${report.onTimeCount}'),
              Text('Late: ${report.lateCount}'),
              Text('Half-Day: ${report.halfDayCount}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _LeaveUtilizationCard extends StatelessWidget {
  final dynamic report;
  const _LeaveUtilizationCard({required this.report});

  @override
  Widget build(BuildContext context) {
    if (report == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Leave Utilization Report',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            'Total Requests: ${report.totalRequests} • Approved Days: ${report.totalApprovedDays}',
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.primaryBlue),
          ),
          const SizedBox(height: 8),
          if ((report.byType as List).isEmpty)
            const Text('No leave utilization records for this period.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          else
            for (final item in report.byType)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${item.leaveType}: ${item.requestsCount} reqs • ${item.approvedDays} approved / ${item.pendingDays} pending days',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
        ],
      ),
    );
  }
}
