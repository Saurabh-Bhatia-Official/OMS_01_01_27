import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/models/employee_model.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/employees/employee_form_dialog.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Employee listing, search, department/status filter, add, edit, and delete.
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final officeId = context.read<OfficeProvider>().selectedOffice?.id;
        context.read<EmployeeProvider>().loadEmployees(officeId: officeId);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openEmployeeForm({EmployeeModel? existing}) {
    final employeeProvider = context.read<EmployeeProvider>();
    final officeId =
        context.read<OfficeProvider>().selectedOffice?.id ?? 'off-1';

    showDialog<void>(
      context: context,
      builder: (_) => EmployeeFormDialog(
        existingEmployee: existing,
        officeId: officeId,
        onSave: (employee) async {
          if (existing == null) {
            final created = await employeeProvider.addEmployee(employee);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(created != null
                    ? 'Employee "${created.fullName}" saved to Neon DB'
                    : (employeeProvider.lastError ?? 'Failed to add employee')),
                backgroundColor: created != null
                    ? AppColors.successGreen
                    : AppColors.dangerRed,
              ),
            );
          } else {
            final updated = await employeeProvider.updateEmployee(employee);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(updated != null
                    ? 'Employee "${updated.fullName}" updated'
                    : (employeeProvider.lastError ?? 'Failed to update employee')),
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

  Future<void> _uploadEmployeeAsset(EmployeeModel emp, bool isPhoto) async {
    final picked = await pickSingleFilePayload(isImage: isPhoto);
    if (picked == null || !mounted) return;

    final provider = context.read<EmployeeProvider>();
    final updated = isPhoto
        ? await provider.uploadEmployeePhoto(emp.id, picked.bytes, picked.name)
        : await provider.uploadEmployeeDocument(
            emp.id, picked.bytes, picked.name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(updated != null
            ? '${isPhoto ? 'Photo' : 'Document'} uploaded to Cloudinary for "${emp.fullName}"'
            : (provider.lastError ?? 'Cloudinary upload failed')),
        backgroundColor:
            updated != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  Future<void> _confirmDelete(EmployeeModel employee) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Employee',
      message:
          'Are you sure you want to remove "${employee.fullName}" (${employee.employeeCode}) from Employee Records?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<EmployeeProvider>();
    final ok = await provider.deleteEmployee(employee.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Employee "${employee.fullName}" deleted'
            : (provider.lastError ?? 'Failed to delete employee')),
        backgroundColor: AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();
    final employees = provider.filteredEmployees;
    final departments = provider.departments;
    final isMobile = Responsive.isMobile(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isMobile ? double.infinity : 290,
              child: TextField(
                controller: _searchController,
                onChanged: provider.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search name, ID, role, email...',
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
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String>(
                  value: departments.contains(provider.departmentFilter)
                      ? provider.departmentFilter
                      : 'All',
                  borderRadius: BorderRadius.circular(12),
                  items: departments
                      .map((dept) => DropdownMenuItem(
                            value: dept,
                            child: Text(
                                dept == 'All' ? 'All Departments' : dept),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) provider.setDepartmentFilter(v);
                  },
                ),
                DropdownButton<String>(
                  value: provider.statusFilter,
                  borderRadius: BorderRadius.circular(12),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                        value: 'On Leave', child: Text('On Leave')),
                    DropdownMenuItem(
                        value: 'Inactive', child: Text('Inactive')),
                  ],
                  onChanged: (v) {
                    if (v != null) provider.setStatusFilter(v);
                  },
                ),
                CustomButton(
                  label: 'Add Employee',
                  icon: Icons.person_add_rounded,
                  onPressed: () => _openEmployeeForm(),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (employees.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.badge_outlined,
                    size: 46, color: AppColors.textMuted),
                const SizedBox(height: 10),
                const Text(
                  'No matching employee records',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Adjust your search or department/status filters.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () {
                    _searchController.clear();
                    provider.clearFilters();
                  },
                  child: const Text('Clear Filters'),
                ),
              ],
            ),
          )
        else if (isMobile)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: employees.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final emp = employees[index];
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emp.fullName,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${emp.employeeCode} • ${emp.designation}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _EmployeeStatusPill(status: emp.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${emp.department} • ${emp.shift}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${emp.email} • ${emp.phone}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _openEmployeeForm(existing: emp),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit'),
                        ),
                        TextButton.icon(
                          onPressed: () => _confirmDelete(emp),
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerRed),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 17),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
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
                horizontalMargin: 16,
                columnSpacing: 16,
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('Employee')),
                  DataColumn(label: Text('Department')),
                  DataColumn(label: Text('Shift')),
                  DataColumn(label: Text('Phone')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: employees.map((emp) {
                  return DataRow(
                    cells: [
                      DataCell(Text(
                        emp.employeeCode,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                        ),
                      )),
                      DataCell(
                        SizedBox(
                          width: 185,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emp.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${emp.designation} • ${emp.email}'
                                '${emp.reportingManagerName != null ? ' • Mgr: ${emp.reportingManagerName}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(Text(emp.department)),
                      DataCell(
                        SizedBox(
                          width: 120,
                          child: Text(
                            emp.shift,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(Text(emp.phone)),
                      DataCell(_EmployeeStatusPill(status: emp.status)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Upload photo (Cloudinary)',
                              icon: Icon(
                                emp.photoUrl != null
                                    ? Icons.portrait_rounded
                                    : Icons.add_a_photo_outlined,
                                color: emp.photoUrl != null
                                    ? AppColors.successGreen
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () =>
                                  _uploadEmployeeAsset(emp, true),
                            ),
                            IconButton(
                              tooltip: 'Upload document (Cloudinary)',
                              icon: Icon(
                                emp.documentUrl != null
                                    ? Icons.description_rounded
                                    : Icons.upload_file_outlined,
                                color: emp.documentUrl != null
                                    ? AppColors.successGreen
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () =>
                                  _uploadEmployeeAsset(emp, false),
                            ),
                            IconButton(
                              tooltip: 'Edit employee',
                              icon: const Icon(Icons.edit_outlined,
                                  color: AppColors.primaryBlue, size: 20),
                              onPressed: () =>
                                  _openEmployeeForm(existing: emp),
                            ),
                            IconButton(
                              tooltip: 'Delete employee',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.dangerRed, size: 20),
                              onPressed: () => _confirmDelete(emp),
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

class _EmployeeStatusPill extends StatelessWidget {
  final String status;

  const _EmployeeStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (status == 'Active') {
      bg = AppColors.lightGreen;
      fg = AppColors.successGreen;
    } else if (status == 'On Leave') {
      bg = AppColors.lightAmber;
      fg = AppColors.warningAmber;
    } else {
      bg = AppColors.lightRed;
      fg = AppColors.dangerRed;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
