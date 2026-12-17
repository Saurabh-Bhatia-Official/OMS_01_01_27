import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 05 & 47: Daily Attendance with Punctuality Tagging & Offline Punch Sync.
class AttendanceModuleView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const AttendanceModuleView({
    super.key,
    required this.isAdmin,
    this.officeId,
  });

  @override
  State<AttendanceModuleView> createState() => _AttendanceModuleViewState();
}

class _AttendanceModuleViewState extends State<AttendanceModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final ops = context.read<OfficeOpsProvider>();
    if (widget.isAdmin) {
      await ops.loadAllAttendance(officeId: widget.officeId);
    } else {
      await ops.loadMyAttendance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final records = ops.attendance;
    final offlineQueue = ops.offlinePunches;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              widget.isAdmin
                  ? 'Organization Attendance & Punctuality (${records.length})'
                  : 'My Attendance & Punctuality (${records.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CustomButton(
                  label: 'Check In',
                  icon: Icons.login_rounded,
                  onPressed: () async {
                    final ok = await ops.checkIn(officeId: widget.officeId);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? 'Checked in successfully'
                            : (ops.lastError ?? 'Check-in failed')),
                        backgroundColor:
                            ok ? AppColors.successGreen : AppColors.warningAmber,
                      ),
                    );
                    if (ok) _refresh();
                  },
                ),
                CustomButton(
                  label: 'Check Out',
                  icon: Icons.logout_rounded,
                  variant: CustomButtonVariant.outlined,
                  onPressed: () async {
                    final ok = await ops.checkOut(officeId: widget.officeId);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? 'Checked out successfully'
                            : (ops.lastError ?? 'Check-out failed')),
                        backgroundColor:
                            ok ? AppColors.primaryBlue : AppColors.warningAmber,
                      ),
                    );
                    if (ok) _refresh();
                  },
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await ops.queueOfflinePunch(
                      officeId: widget.officeId ?? 'off-1',
                      action: 'CHECK_IN',
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Offline punch cached locally'),
                        backgroundColor: AppColors.primaryBlue,
                      ),
                    );
                  },
                  icon: const Icon(Icons.cloud_off_rounded, size: 17),
                  label: const Text('Cache Offline'),
                ),
              ],
            ),
          ],
        ),
        if (offlineQueue.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.lightAmber,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warningAmber),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${offlineQueue.length} offline punch(es) queued for conflict-free sync',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final synced = await ops.syncOfflinePunches(
                        officeId: widget.officeId);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(synced != null
                            ? 'Synced $synced offline punch(es) to Neon DB'
                            : (ops.lastError ?? 'Offline sync failed')),
                        backgroundColor: synced != null
                            ? AppColors.successGreen
                            : AppColors.dangerRed,
                      ),
                    );
                  },
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text('Sync Now'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (ops.isLoading && records.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (records.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.calendar_today_outlined,
            title: 'No attendance records found',
            subtitle: 'Use Check In above to record today’s attendance.',
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final rec = records[index];
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(Icons.access_time_rounded,
                        color: AppColors.primaryBlue, size: 20),
                  ),
                  title: Text(
                    rec.userName != null
                        ? '${rec.userName} • ${rec.workDate}'
                        : rec.workDate,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'In: ${_fmtTime(rec.checkInTime)} • Out: ${_fmtTime(rec.checkOutTime)}'
                    '${rec.lateMinutes > 0 ? ' • Late: ${rec.lateMinutes}m' : ''}'
                    '${rec.syncSource == 'OFFLINE_SYNC' ? ' • Offline Synced' : ''}'
                    '${rec.officeName != null ? ' • ${rec.officeName}' : ''}',
                  ),
                  trailing: _StatusBadge(label: rec.status),
                );
              },
            ),
          ),
      ],
    );
  }

  String _fmtTime(DateTime? dt) {
    if (dt == null) return '--:--';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// Module 06: Shift Definitions (Standard/Rotational/Flexible, Grace Periods) & Coverage Roster.
class ShiftsRosterModuleView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const ShiftsRosterModuleView({
    super.key,
    required this.isAdmin,
    this.officeId,
  });

  @override
  State<ShiftsRosterModuleView> createState() => _ShiftsRosterModuleViewState();
}

class _ShiftsRosterModuleViewState extends State<ShiftsRosterModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context
          .read<OfficeOpsProvider>()
          .loadShiftsAndRoster(officeId: widget.officeId);
      context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId);
    });
  }

  void _openCreateShift() {
    final nameCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '09:00');
    final endCtrl = TextEditingController(text: '17:30');
    final graceCtrl = TextEditingController(text: '15');
    String shiftType = 'Standard';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Shift Definition'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Shift Name'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: shiftType,
                  decoration: const InputDecoration(labelText: 'Shift Type'),
                  items: const [
                    DropdownMenuItem(value: 'Standard', child: Text('Standard')),
                    DropdownMenuItem(
                        value: 'Rotational', child: Text('Rotational')),
                    DropdownMenuItem(value: 'Flexible', child: Text('Flexible')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => shiftType = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Start (HH:MM)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: endCtrl,
                        decoration:
                            const InputDecoration(labelText: 'End (HH:MM)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: graceCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Grace Period (mins)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.createShift(
                  officeId: widget.officeId,
                  name: nameCtrl.text.trim(),
                  shiftType: shiftType,
                  startTime: startCtrl.text.trim(),
                  endTime: endCtrl.text.trim(),
                  gracePeriodMinutes: int.tryParse(graceCtrl.text.trim()) ?? 15,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Shift "${created.name}" created'
                        : (ops.lastError ?? 'Failed to create shift')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Save Shift'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      startCtrl.dispose();
      endCtrl.dispose();
      graceCtrl.dispose();
    });
  }

  void _openAssignRoster() {
    final ops = context.read<OfficeOpsProvider>();
    final employees = context.read<EmployeeProvider>().employees;
    final shifts = ops.shifts;
    if (employees.isEmpty || shifts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Need at least one employee and one shift definition.'),
          backgroundColor: AppColors.warningAmber,
        ),
      );
      return;
    }

    String empId = employees.first.id;
    String shiftId = shifts.first.id;
    final dateCtrl = TextEditingController(
        text: DateTime.now().toIso8601String().split('T').first);
    String coverage = 'Confirmed';
    final officeId = widget.officeId ??
        context.read<OfficeProvider>().offices.firstOrNull?.id ??
        'off-1';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Assign Shift Roster'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: empId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Employee'),
                  items: employees
                      .map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text('${e.fullName} (${e.department})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => empId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: shiftId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Shift'),
                  items: shifts
                      .map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                                '${s.name} (${s.startTime}-${s.endTime})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => shiftId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: coverage,
                  decoration:
                      const InputDecoration(labelText: 'Coverage Status'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Scheduled', child: Text('Scheduled')),
                    DropdownMenuItem(
                        value: 'Confirmed', child: Text('Confirmed')),
                    DropdownMenuItem(
                        value: 'Backup Needed', child: Text('Backup Needed')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => coverage = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final assigned = await ops.assignRoster(
                  officeId: officeId,
                  employeeId: empId,
                  shiftId: shiftId,
                  rosterDate: dateCtrl.text.trim(),
                  coverageStatus: coverage,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(assigned != null
                        ? 'Assigned ${assigned.employeeName} to ${assigned.shiftName}'
                        : (ops.lastError ?? 'Failed to assign roster')),
                    backgroundColor: assigned != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    ).whenComplete(dateCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final shifts = ops.shifts;
    final roster = ops.roster;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Shift Definitions & Grace Rules (${shifts.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.isAdmin)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CustomButton(
                    label: 'New Shift',
                    icon: Icons.schedule_rounded,
                    onPressed: _openCreateShift,
                  ),
                  CustomButton(
                    label: 'Assign Roster',
                    icon: Icons.assignment_ind_rounded,
                    variant: CustomButtonVariant.outlined,
                    onPressed: _openAssignRoster,
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (shifts.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.schedule_outlined,
            title: 'No shift definitions yet',
            subtitle:
                'Define Standard, Rotational, or Flexible shifts with grace periods.',
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: shifts
                .map((s) => Container(
                      width: 280,
                      padding: const EdgeInsets.all(14),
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
                                child: Text(s.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                              ),
                              _StatusBadge(label: s.shiftType),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('${s.startTime} – ${s.endTime}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryBlue)),
                          const SizedBox(height: 4),
                          Text(
                            'Grace: ${s.gracePeriodMinutes}m • Half-Day: ${s.halfDayThresholdMinutes}m',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          if (widget.isAdmin)
                            Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                tooltip: 'Delete shift',
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppColors.dangerRed, size: 19),
                                onPressed: () => ops.deleteShift(s.id),
                              ),
                            ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        const SizedBox(height: 22),
        Text(
          'Daily Shift Coverage Roster (${roster.length})',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (roster.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.groups_outlined,
            title: 'No roster assignments',
            subtitle:
                'Assign employees to shifts to track daily floor coverage.',
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: roster.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final r = roster[index];
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(Icons.badge_outlined,
                        color: AppColors.primaryBlue, size: 20),
                  ),
                  title: Text('${r.employeeName} • ${r.shiftName}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${r.rosterDate} • ${r.shiftTime} • ${r.department} (${r.officeName})'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatusBadge(label: r.coverageStatus),
                      if (widget.isAdmin)
                        IconButton(
                          tooltip: 'Remove assignment',
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.dangerRed),
                          onPressed: () => ops.deleteRoster(r.id),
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

/// Module 11: Document Repository with Structured Folders, Search & In-App Preview.
class DocumentsModuleView extends StatefulWidget {
  const DocumentsModuleView({super.key});

  @override
  State<DocumentsModuleView> createState() => _DocumentsModuleViewState();
}

class _DocumentsModuleViewState extends State<DocumentsModuleView> {
  String _selectedFolder = 'All';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OfficeOpsProvider>().loadMedia();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadFile(bool isImage) async {
    final picked = await pickSingleFilePayload(isImage: isImage);
    if (picked == null || !mounted) return;

    final folder = _selectedFolder == 'All'
        ? (isImage ? 'oms/images' : 'oms/policies')
        : _selectedFolder;
    final ops = context.read<OfficeOpsProvider>();
    final uploaded = await ops.uploadMedia(
      isImage: isImage,
      bytes: picked.bytes,
      filename: picked.name,
      folder: folder,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(uploaded != null
            ? 'Uploaded "${uploaded.fileName}" to $folder'
            : (ops.lastError ?? 'Cloudinary upload failed')),
        backgroundColor:
            uploaded != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  void _previewMedia(MediaFileModel file) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(file.fileName,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (file.fileType == 'IMAGE')
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    file.secureUrl,
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      height: 120,
                      child: Center(child: Text('Preview unavailable')),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.description_rounded,
                          size: 48, color: AppColors.primaryBlue),
                      const SizedBox(height: 8),
                      Text(file.contentType,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text('Folder: ${file.folder ?? 'General'}'),
              Text('Size: ${(file.fileSize / 1024).toStringAsFixed(1)} KB'),
              Text('Uploaded By: ${file.uploadedBy ?? 'System'}'),
              const SizedBox(height: 6),
              SelectableText(
                file.secureUrl,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.primaryBlue),
              ),
            ],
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
    final ops = context.watch<OfficeOpsProvider>();
    final files = ops.mediaFiles;
    final folders = {
      'All',
      'oms/policies',
      'oms/handbooks',
      'oms/employees/documents',
      ...ops.mediaFolders,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Document & Media Repository (${files.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CustomButton(
                  label: 'Upload Image',
                  icon: Icons.add_photo_alternate_outlined,
                  onPressed: () => _uploadFile(true),
                ),
                CustomButton(
                  label: 'Upload Document',
                  icon: Icons.upload_file_rounded,
                  variant: CustomButtonVariant.outlined,
                  onPressed: () => _uploadFile(false),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (v) =>
                    ops.loadMedia(folder: _selectedFolder, search: v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search files...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            DropdownButton<String>(
              value: folders.contains(_selectedFolder) ? _selectedFolder : 'All',
              items: folders
                  .map((f) => DropdownMenuItem(
                      value: f, child: Text(f == 'All' ? 'All Folders' : f)))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedFolder = v);
                  ops.loadMedia(folder: v, search: _searchCtrl.text.trim());
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading && files.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (files.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.cloud_upload_outlined,
            title: 'No uploaded files in this folder',
            subtitle:
                'Upload images or PDF/DOC/CSV documents into structured Cloudinary folders.',
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: files.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final f = files[index];
                return ListTile(
                  onTap: () => _previewMedia(f),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(
                      f.fileType == 'IMAGE'
                          ? Icons.image_outlined
                          : Icons.description_outlined,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    f.fileName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${f.folder ?? 'General'} • ${f.fileType} • ${(f.fileSize / 1024).toStringAsFixed(1)} KB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Preview file',
                        icon: const Icon(Icons.visibility_outlined,
                            color: AppColors.primaryBlue),
                        onPressed: () => _previewMedia(f),
                      ),
                      IconButton(
                        tooltip: 'Delete file',
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.dangerRed),
                        onPressed: () async {
                          final ok = await ops.deleteMedia(f.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok
                                  ? 'Deleted "${f.fileName}"'
                                  : (ops.lastError ?? 'Failed to delete file')),
                              backgroundColor: AppColors.dangerRed,
                            ),
                          );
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

/// Module 10: Notice & Announcement Board with Category Tagging.
class NoticesModuleView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const NoticesModuleView({
    super.key,
    required this.isAdmin,
    this.officeId,
  });

  @override
  State<NoticesModuleView> createState() => _NoticesModuleViewState();
}

class _NoticesModuleViewState extends State<NoticesModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OfficeOpsProvider>().loadNotices(officeId: widget.officeId);
      }
    });
  }

  void _openCreateNotice() {
    final titleCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    String category = 'General';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Publish Notice'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'General', child: Text('General')),
                    DropdownMenuItem(value: 'Urgent', child: Text('Urgent')),
                    DropdownMenuItem(value: 'Holiday', child: Text('Holiday')),
                    DropdownMenuItem(value: 'Policy', child: Text('Policy')),
                    DropdownMenuItem(value: 'Training', child: Text('Training')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Notice Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailCtrl,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'Announcement Detail'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    detailCtrl.text.trim().isEmpty) {
                  return;
                }
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.createNotice(
                  officeId: widget.officeId,
                  title: titleCtrl.text.trim(),
                  detail: detailCtrl.text.trim(),
                  category: category,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Notice published'
                        : (ops.lastError ?? 'Failed to publish notice')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      detailCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final notices = ops.notices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Notices & Announcements (${notices.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.isAdmin)
              CustomButton(
                label: 'New Notice',
                icon: Icons.campaign_rounded,
                onPressed: _openCreateNotice,
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading && notices.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (notices.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.campaign_outlined,
            title: 'No notices published',
            subtitle: 'Organization announcements will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: notices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final n = notices[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.campaign_rounded,
                        color: AppColors.primaryBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(n.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                              _StatusBadge(label: n.category),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(n.detail,
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13)),
                          const SizedBox(height: 6),
                          Text(
                            '${n.officeName ?? 'All Offices'} • ${Formatters.relativeTime(n.publishedAt)}',
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (widget.isAdmin)
                      IconButton(
                        tooltip: 'Delete notice',
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.dangerRed),
                        onPressed: () => ops.deleteNotice(n.id),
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

/// Module 07: Leave Management & Integrated Holiday Calendar.
class LeavesModuleView extends StatefulWidget {
  final bool isAdmin;
  final String officeId;

  const LeavesModuleView({
    super.key,
    required this.isAdmin,
    required this.officeId,
  });

  @override
  State<LeavesModuleView> createState() => _LeavesModuleViewState();
}

class _LeavesModuleViewState extends State<LeavesModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ops = context.read<OfficeOpsProvider>();
      if (widget.isAdmin) {
        ops.loadAllLeaves();
      } else {
        ops.loadMyLeaves();
      }
      ops.loadHolidays(officeId: widget.isAdmin ? null : widget.officeId);
    });
  }

  void _openAddHoliday() {
    final nameCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
      text: DateTime.now().toIso8601String().split('T').first,
    );
    String type = 'Public';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Holiday'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Holiday Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Holiday Type'),
                  items: const [
                    DropdownMenuItem(value: 'Public', child: Text('Public')),
                    DropdownMenuItem(value: 'Regional', child: Text('Regional')),
                    DropdownMenuItem(value: 'Optional', child: Text('Optional')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.createHoliday(
                  holidayDate: dateCtrl.text.trim(),
                  name: nameCtrl.text.trim(),
                  holidayType: type,
                  optional: type == 'Optional',
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Holiday "${created.name}" added'
                        : (ops.lastError ?? 'Failed to add holiday')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      dateCtrl.dispose();
    });
  }

  void _openApplyLeave() {
    String leaveType = 'Casual Leave';
    final startCtrl = TextEditingController(
      text: DateTime.now()
          .add(const Duration(days: 1))
          .toIso8601String()
          .split('T')
          .first,
    );
    final endCtrl = TextEditingController(
      text: DateTime.now()
          .add(const Duration(days: 1))
          .toIso8601String()
          .split('T')
          .first,
    );
    final reasonCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Apply for Leave'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: leaveType,
                  decoration: const InputDecoration(labelText: 'Leave Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Casual Leave', child: Text('Casual Leave')),
                    DropdownMenuItem(
                        value: 'Sick Leave', child: Text('Sick Leave')),
                    DropdownMenuItem(
                        value: 'Earned Leave', child: Text('Earned Leave')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => leaveType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: startCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Start Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: endCtrl,
                  decoration:
                      const InputDecoration(labelText: 'End Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Reason'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reasonCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.applyLeave(
                  officeId: widget.officeId,
                  leaveType: leaveType,
                  startDate: startCtrl.text.trim(),
                  endDate: endCtrl.text.trim(),
                  reason: reasonCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Leave request submitted (${created.daysCount} working day(s))'
                        : (ops.lastError ?? 'Failed to submit leave')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      startCtrl.dispose();
      endCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final leaves = ops.leaves;
    final holidays = ops.holidays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              widget.isAdmin
                  ? 'Leave Requests (${leaves.length})'
                  : 'My Leave Applications (${leaves.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (!widget.isAdmin)
              CustomButton(
                label: 'Apply Leave',
                icon: Icons.add_rounded,
                onPressed: _openApplyLeave,
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading && leaves.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (leaves.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.event_available_outlined,
            title: 'No leave requests',
            subtitle: 'Submitted leave applications will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leaves.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final l = leaves[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l.userName ?? 'Employee'} • ${l.leaveType} (${l.daysCount}d)',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l.startDate} → ${l.endDate} • ${l.reason}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(label: l.status),
                    if (widget.isAdmin && l.status == 'Pending') ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Approve',
                        icon: const Icon(Icons.check_circle_outline_rounded,
                            color: AppColors.successGreen),
                        onPressed: () =>
                            ops.updateLeaveStatus(l.id, 'Approved'),
                      ),
                      IconButton(
                        tooltip: 'Reject',
                        icon: const Icon(Icons.cancel_outlined,
                            color: AppColors.dangerRed),
                        onPressed: () =>
                            ops.updateLeaveStatus(l.id, 'Rejected'),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Organization Holiday Calendar (${holidays.length})',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.isAdmin)
              OutlinedButton.icon(
                onPressed: _openAddHoliday,
                icon: const Icon(Icons.event_rounded, size: 18),
                label: const Text('Add Holiday'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (holidays.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.celebration_outlined,
            title: 'No holidays configured',
            subtitle: 'Public and regional holidays will exclude leave days.',
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: holidays.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final h = holidays[index];
                return ListTile(
                  leading: const Icon(Icons.event_available_rounded,
                      color: AppColors.primaryBlue),
                  title: Text(h.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${h.holidayDate} • ${h.holidayType} (${h.officeName ?? 'All Offices'})'),
                  trailing: widget.isAdmin
                      ? IconButton(
                          tooltip: 'Delete holiday',
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.dangerRed),
                          onPressed: () => ops.deleteHoliday(h.id),
                        )
                      : _StatusBadge(label: h.holidayType),
                );
              },
            ),
          ),
      ],
    );
  }
}

class TasksModuleView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const TasksModuleView({
    super.key,
    required this.isAdmin,
    this.officeId,
  });

  @override
  State<TasksModuleView> createState() => _TasksModuleViewState();
}

class _TasksModuleViewState extends State<TasksModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OfficeOpsProvider>().loadTasks(officeId: widget.officeId);
      }
    });
  }

  void _openCreateTask() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String priority = 'Medium';
    final fallbackOfficeId = widget.officeId ??
        context.read<OfficeProvider>().offices.firstOrNull?.id ??
        'off-1';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Task'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Task Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'High', child: Text('High')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => priority = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.createTask(
                  officeId: fallbackOfficeId,
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  priority: priority,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Task created'
                        : (ops.lastError ?? 'Failed to create task')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      descCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final tasks = ops.tasks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Tasks (${tasks.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            CustomButton(
              label: 'Add Task',
              icon: Icons.add_task_rounded,
              onPressed: _openCreateTask,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading && tasks.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (tasks.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.task_alt_rounded,
            title: 'No tasks assigned',
            subtitle: 'Create a task to track daily office deliverables.',
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final t = tasks[index];
                final done = t.status == 'Completed';
                return ListTile(
                  leading: Checkbox(
                    value: done,
                    onChanged: (val) => ops.updateTaskStatus(
                        t.id, (val ?? false) ? 'Completed' : 'Pending'),
                  ),
                  title: Text(
                    t.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    '${t.priority} Priority • Due: ${t.dueDate ?? 'TBD'}'
                    '${t.officeName != null ? ' • ${t.officeName}' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatusBadge(label: t.status),
                      IconButton(
                        tooltip: 'Delete task',
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.dangerRed),
                        onPressed: () => ops.deleteTask(t.id),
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

/// Module 09: Meetings & Room Scheduling with Virtual Video Links, Participants & Reminders.
class MeetingsModuleView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const MeetingsModuleView({
    super.key,
    required this.isAdmin,
    this.officeId,
  });

  @override
  State<MeetingsModuleView> createState() => _MeetingsModuleViewState();
}

class _MeetingsModuleViewState extends State<MeetingsModuleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context
            .read<OfficeOpsProvider>()
            .loadMeetings(officeId: widget.officeId);
      }
    });
  }

  void _openCreateMeeting() {
    final titleCtrl = TextEditingController();
    final slotCtrl = TextEditingController(text: '11:00 AM – 12:00 PM');
    final locCtrl = TextEditingController(text: 'Conference Room A');
    final dateCtrl = TextEditingController(
      text: DateTime.now().toIso8601String().split('T').first,
    );
    final videoCtrl = TextEditingController();
    final participantsCtrl = TextEditingController();
    final reminderCtrl = TextEditingController(text: '15');
    String meetingType = 'In-Person';

    final fallbackOfficeId = widget.officeId ??
        context.read<OfficeProvider>().offices.firstOrNull?.id ??
        'off-1';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Schedule Meeting'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Meeting Title'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: meetingType,
                    decoration:
                        const InputDecoration(labelText: 'Meeting Mode'),
                    items: const [
                      DropdownMenuItem(
                          value: 'In-Person', child: Text('In-Person Room')),
                      DropdownMenuItem(
                          value: 'Virtual', child: Text('Virtual Video Call')),
                      DropdownMenuItem(
                          value: 'Hybrid', child: Text('Hybrid')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => meetingType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: slotCtrl,
                    decoration: const InputDecoration(labelText: 'Time Slot'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: locCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Room / Location'),
                  ),
                  if (meetingType != 'In-Person') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: videoCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Video Link (Meet/Zoom)'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: participantsCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Participants (comma-separated)'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dateCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Date (YYYY-MM-DD)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: reminderCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Reminder (mins before)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final created = await ops.createMeeting(
                  officeId: fallbackOfficeId,
                  title: titleCtrl.text.trim(),
                  timeSlot: slotCtrl.text.trim(),
                  locationOrDetail: locCtrl.text.trim(),
                  meetingDate: dateCtrl.text.trim(),
                  meetingType: meetingType,
                  videoLink: videoCtrl.text.trim(),
                  participants: participantsCtrl.text.trim(),
                  reminderMinutes: int.tryParse(reminderCtrl.text.trim()) ?? 15,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Meeting scheduled'
                        : (ops.lastError ?? 'Failed to schedule meeting')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Schedule'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      slotCtrl.dispose();
      locCtrl.dispose();
      dateCtrl.dispose();
      videoCtrl.dispose();
      participantsCtrl.dispose();
      reminderCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final meetings = ops.meetings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Meetings & Room Scheduling (${meetings.length})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            CustomButton(
              label: 'Schedule Meeting',
              icon: Icons.event_available_rounded,
              onPressed: _openCreateMeeting,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading && meetings.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (meetings.isEmpty)
          const _EmptyModuleCard(
            icon: Icons.event_note_outlined,
            title: 'No meetings scheduled',
            subtitle: 'Scheduled meetings and video calls will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: meetings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final m = meetings[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: m.highlighted
                        ? AppColors.primaryBlue
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      m.meetingType == 'Virtual'
                          ? Icons.videocam_rounded
                          : Icons.calendar_month_rounded,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(m.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                              _StatusBadge(label: m.meetingType),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${m.meetingDate} • ${m.timeSlot} • ${m.locationOrDetail} • Reminder: ${m.reminderMinutes}m',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                          if (m.videoLink != null && m.videoLink!.isNotEmpty)
                            Text(
                              'Link: ${m.videoLink}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.primaryBlue),
                            ),
                          if (m.participants != null &&
                              m.participants!.isNotEmpty)
                            Text(
                              'Participants (${m.participantCount}): ${m.participants}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete meeting',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.dangerRed),
                      onPressed: () => ops.deleteMeeting(m.id),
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

class _StatusBadge extends StatelessWidget {
  final String label;

  const _StatusBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final lower = label.toLowerCase();
    final Color bg;
    final Color fg;
    if (lower == 'approved' ||
        lower == 'completed' ||
        lower == 'on time' ||
        lower == 'present' ||
        lower == 'confirmed') {
      bg = AppColors.lightGreen;
      fg = AppColors.successGreen;
    } else if (lower == 'rejected' ||
        lower == 'urgent' ||
        lower == 'half-day') {
      bg = AppColors.lightRed;
      fg = AppColors.dangerRed;
    } else if (lower == 'late' || lower == 'backup needed') {
      bg = AppColors.lightAmber;
      fg = AppColors.warningAmber;
    } else {
      bg = AppColors.lightBlue;
      fg = AppColors.primaryBlue;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _EmptyModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyModuleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
