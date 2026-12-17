import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/offices/office_form_dialog.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Office listing, search, filter, add, edit, and delete view for Super Admin.
class OfficesScreen extends StatefulWidget {
  const OfficesScreen({super.key});

  @override
  State<OfficesScreen> createState() => _OfficesScreenState();
}

class _OfficesScreenState extends State<OfficesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OfficeProvider>().loadOffices();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openOfficeForm({OfficeModel? existing}) {
    final provider = context.read<OfficeProvider>();
    showDialog<void>(
      context: context,
      builder: (_) => OfficeFormDialog(
        existingOffice: existing,
        onSave: (office) async {
          if (existing == null) {
            final created = await provider.addOffice(office);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(created != null
                    ? 'Office "${created.name}" saved to Neon DB'
                    : (provider.lastError ?? 'Failed to add office')),
                backgroundColor: created != null
                    ? AppColors.successGreen
                    : AppColors.dangerRed,
              ),
            );
          } else {
            final updated = await provider.updateOffice(office);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(updated != null
                    ? 'Office "${updated.name}" updated'
                    : (provider.lastError ?? 'Failed to update office')),
                backgroundColor: updated != null
                    ? AppColors.primaryBlue
                    : AppColors.dangerRed,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _uploadLogo(OfficeModel office) async {
    final picked = await pickSingleFilePayload(isImage: true);
    if (picked == null || !mounted) return;

    final provider = context.read<OfficeProvider>();
    final updated =
        await provider.uploadOfficeLogo(office.id, picked.bytes, picked.name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(updated != null
            ? 'Logo uploaded to Cloudinary for "${office.name}"'
            : (provider.lastError ?? 'Cloudinary logo upload failed')),
        backgroundColor:
            updated != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  Future<void> _confirmDelete(OfficeModel office) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Office',
      message:
          'Are you sure you want to remove "${office.name}"? This removes the record from Neon PostgreSQL.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<OfficeProvider>();
    final ok = await provider.deleteOffice(office.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Office "${office.name}" deleted'
            : (provider.lastError ?? 'Failed to delete office')),
        backgroundColor: AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OfficeProvider>();
    final offices = provider.filteredOffices;
    final isMobile = Responsive.isMobile(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toolbar: Search + Status filter + Add button
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isMobile ? double.infinity : 300,
              child: TextField(
                controller: _searchController,
                onChanged: provider.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search office name, code, city...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: provider.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            provider.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  value: provider.statusFilter,
                  borderRadius: BorderRadius.circular(12),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                        value: 'Inactive', child: Text('Inactive')),
                  ],
                  onChanged: (v) {
                    if (v != null) provider.setStatusFilter(v);
                  },
                ),
                const SizedBox(width: 12),
                CustomButton(
                  label: 'Add Office',
                  icon: Icons.add_rounded,
                  onPressed: () => _openOfficeForm(),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (offices.isEmpty)
          _EmptyOfficeState(
            onReset: () {
              _searchController.clear();
              provider.clearFilters();
            },
          )
        else if (isMobile)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: offices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final office = offices[index];
              return _MobileOfficeTile(
                office: office,
                onEdit: () => _openOfficeForm(existing: office),
                onDelete: () => _confirmDelete(office),
              );
            },
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(AppColors.lightBlue),
                horizontalMargin: 12,
                columnSpacing: 12,
                columns: const [
                  DataColumn(label: Text('Office Name')),
                  DataColumn(label: Text('12-Digit Code')),
                  DataColumn(label: Text('Location')),
                  DataColumn(label: Text('Manager')),
                  DataColumn(label: Text('Users')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: offices.map((office) {
                  return DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 150,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                office.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                office.type,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(
                          Text(Formatters.formatTwelveDigitCode(office.code))),
                      DataCell(
                        SizedBox(
                          width: 110,
                          child: Text(
                            office.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 95,
                          child: Text(
                            office.managerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(Text('${office.userCount}')),
                      DataCell(_StatusPill(status: office.status)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Upload logo (Cloudinary)',
                              icon: Icon(
                                office.logoUrl != null
                                    ? Icons.image_rounded
                                    : Icons.add_photo_alternate_outlined,
                                color: office.logoUrl != null
                                    ? AppColors.successGreen
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => _uploadLogo(office),
                            ),
                            IconButton(
                              tooltip: 'Edit office',
                              icon: const Icon(Icons.edit_outlined,
                                  color: AppColors.primaryBlue, size: 20),
                              onPressed: () =>
                                  _openOfficeForm(existing: office),
                            ),
                            IconButton(
                              tooltip: 'Delete office',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.dangerRed, size: 20),
                              onPressed: () => _confirmDelete(office),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}

class _MobileOfficeTile extends StatelessWidget {
  final OfficeModel office;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileOfficeTile({
    required this.office,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  office.name,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StatusPill(status: office.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${office.location} • Manager: ${office.managerName}',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            'Code: ${Formatters.formatTwelveDigitCode(office.code)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.dangerRed),
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final active = status == 'Active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.lightGreen : AppColors.lightRed,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: active ? AppColors.successGreen : AppColors.dangerRed,
        ),
      ),
    );
  }
}

class _EmptyOfficeState extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptyOfficeState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded,
              size: 46, color: AppColors.textMuted),
          const SizedBox(height: 12),
          const Text(
            'No matching offices found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try clearing your search or status filter.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onReset,
            child: const Text('Clear Filters'),
          ),
        ],
      ),
    );
  }
}
