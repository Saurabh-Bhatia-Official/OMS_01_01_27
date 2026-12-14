import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Shared Reports & Analytics screen powered by Spring Boot /api/reports endpoints.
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

  void _loadReports() {
    if (!mounted) return;
    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    context.read<OfficeOpsProvider>().loadReportsSummary(
          superAdmin: widget.isSuperAdmin,
          period: _selectedPeriod,
          officeId: widget.isSuperAdmin ? null : officeId,
        );
  }

  Future<void> _exportCsv(String title) async {
    final opsProvider = context.read<OfficeOpsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final bytes = await opsProvider.exportReport(
      title: title,
      period: _selectedPeriod,
      superAdmin: widget.isSuperAdmin,
    );
    if (!mounted) return;

    if (bytes == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(opsProvider.errorMessage ?? 'Failed to export report'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    if (widget.isSuperAdmin) {
      context.read<OfficeProvider>().fetchActivities();
    }

    final csvPreview = utf8.decode(bytes, allowMalformed: true);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.download_done_rounded,
                color: AppColors.successGreen),
            const SizedBox(width: 10),
            Expanded(child: Text('Exported: $title')),
          ],
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Generated ${bytes.length} bytes ($_selectedPeriod) from Neon PostgreSQL.',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SelectableText(
                    csvPreview.split('\n').take(12).join('\n'),
                    style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final opsProvider = context.watch<OfficeOpsProvider>();
    final summary = opsProvider.reportsSummary;
    final breakdown = summary?.breakdown ?? [];
    final reports = summary?.availableReports ?? [];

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
                  'Live PostgreSQL metrics and downloadable CSV summaries',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
                    if (v != null) {
                      setState(() => _selectedPeriod = v);
                      _loadReports();
                    }
                  },
                ),
                const SizedBox(width: 12),
                CustomButton(
                  label: 'Export All',
                  icon: Icons.download_rounded,
                  onPressed: () => _exportCsv('Full OMS Report Bundle'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (opsProvider.isLoading && summary == null)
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
                              value: item.progress.clamp(0.0, 1.0),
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
                      label: const Text('Export'),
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
