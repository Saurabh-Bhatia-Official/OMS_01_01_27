import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/calendar_file_helper.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 4: REST API Keys & Calendar Integrations UI.
///
/// Calendar export follows the manual file-based workflow:
/// OMS Calendar Events -> Export .ics File -> Download -> Open Google Calendar -> Import.
/// No Google OAuth, API keys, or automatic synchronization are used.
class ApiCalendarView extends StatefulWidget {
  final String? officeId;

  const ApiCalendarView({super.key, this.officeId});

  @override
  State<ApiCalendarView> createState() => _ApiCalendarViewState();
}

class _ApiCalendarViewState extends State<ApiCalendarView> {
  static const String _googleCalendarUrl = 'https://calendar.google.com/';

  final Set<String> _selectedEventIds = <String>{};
  DateTime? _startDate;
  DateTime? _endDate;
  String? _lastExportedPath;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadApiCalendarModule(officeId: widget.officeId);
    });
  }

  String _fmtIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _fmtDisplayDate(dynamic raw) {
    if (raw == null) return '-';
    final s = '$raw';
    if (s.isEmpty || s == 'null') return '-';
    return s.length > 10 ? s.substring(0, 10) : s;
  }

  // ==================== REST API KEYS ====================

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

  // ==================== CALENDAR EXPORT HELPERS ====================

  Future<void> _saveAndNotify(List<int>? bytes, String filename) async {
    final ent = context.read<EnterpriseProvider>();
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      showEntSnack(context, false, '', ent.lastError ?? 'No calendar events available to export.');
      return;
    }

    final savedPath = await saveCalendarIcsBytes(Uint8List.fromList(bytes), filename);
    if (!mounted) return;
    setState(() {
      _lastExportedPath = savedPath ?? filename;
    });
    showEntSnack(
      context,
      true,
      savedPath != null
          ? 'Calendar exported to: $savedPath'
          : 'Generated $filename (${bytes.length} bytes). Use desktop download to save locally.',
      null,
    );
  }

  Future<void> _exportAllEvents() async {
    setState(() => _isExporting = true);
    try {
      final ent = context.read<EnterpriseProvider>();
      final bytes = await ent.exportCalendarIcsBytes(officeId: widget.officeId);
      final today = _fmtIsoDate(DateTime.now());
      await _saveAndNotify(bytes, 'oms_calendar_$today.ics');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportUpcomingEvents() async {
    setState(() => _isExporting = true);
    try {
      final ent = context.read<EnterpriseProvider>();
      final bytes = await ent.exportCalendarIcsBytes(officeId: widget.officeId, upcomingOnly: true);
      final today = _fmtIsoDate(DateTime.now());
      await _saveAndNotify(bytes, 'oms_calendar_upcoming_$today.ics');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportSelectedEvents() async {
    if (_selectedEventIds.isEmpty) {
      showEntSnack(context, false, '', 'Select at least one calendar event to export.');
      return;
    }
    setState(() => _isExporting = true);
    try {
      final ent = context.read<EnterpriseProvider>();
      final bytes = await ent.exportSelectedCalendarIcsBytes(
        _selectedEventIds.toList(),
        officeId: widget.officeId,
      );
      final today = _fmtIsoDate(DateTime.now());
      await _saveAndNotify(bytes, 'oms_calendar_selected_$today.ics');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportDateRangeEvents() async {
    if (_startDate == null || _endDate == null) {
      showEntSnack(context, false, '', 'Please select both Start Date and End Date.');
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      showEntSnack(context, false, '', 'End date cannot be earlier than start date.');
      return;
    }
    final startStr = _fmtIsoDate(_startDate!);
    final endStr = _fmtIsoDate(_endDate!);
    setState(() => _isExporting = true);
    try {
      final ent = context.read<EnterpriseProvider>();
      final bytes = await ent.exportCalendarIcsBytes(
        officeId: widget.officeId,
        startDate: startStr,
        endDate: endStr,
      );
      await _saveAndNotify(bytes, 'oms_calendar_${startStr}_to_$endStr.ics');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? (_startDate ?? DateTime.now()) : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _openGoogleCalendar() async {
    final opened = await openExternalCalendarUrl(_googleCalendarUrl);
    if (!mounted) return;
    if (opened) {
      showEntSnack(context, true, 'Opened Google Calendar in your browser.', null);
    } else {
      Clipboard.setData(const ClipboardData(text: _googleCalendarUrl));
      showEntSnack(
        context,
        true,
        'Open $_googleCalendarUrl in a new browser tab (URL copied to clipboard).',
        null,
      );
    }
  }

  void _openPreviewCalendarModal(List<Map<String, dynamic>> events) {
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final allIds = events.map((e) => '${e['id']}').toSet();
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.event_note_rounded, color: AppColors.primaryBlue, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text('Calendar Events Preview (${events.length})')),
                if (events.isNotEmpty) ...[
                  TextButton(
                    onPressed: () {
                      setS(() => _selectedEventIds.addAll(allIds));
                      setState(() {});
                    },
                    child: const Text('Select All'),
                  ),
                  TextButton(
                    onPressed: () {
                      setS(() => _selectedEventIds.clear());
                      setState(() {});
                    },
                    child: const Text('Deselect All'),
                  ),
                ],
              ],
            ),
            content: SizedBox(
              width: 720,
              height: 460,
              child: events.isEmpty
                  ? const Center(
                      child: Text(
                        'No OMS calendar events found in PostgreSQL.\nSchedule meetings to preview and export them here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: events.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final ev = events[i];
                        final id = '${ev['id']}';
                        final checked = _selectedEventIds.contains(id);
                        return CheckboxListTile(
                          value: checked,
                          onChanged: (v) {
                            setS(() {
                              if (v == true) {
                                _selectedEventIds.add(id);
                              } else {
                                _selectedEventIds.remove(id);
                              }
                            });
                            setState(() {});
                          },
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${ev['title'] ?? 'OMS Event'}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              ),
                              StatusChip(label: '${ev['status'] ?? 'Scheduled'}'),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (ev['description'] != null && '${ev['description']}'.trim().isNotEmpty)
                                  Text(
                                    '${ev['description']}'.replaceAll('\n', ' • '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                const SizedBox(height: 3),
                                Text(
                                  'Start: ${_fmtDisplayDate(ev['startDate'])} ${ev['startTime'] ?? ''}  |  '
                                  'End: ${_fmtDisplayDate(ev['endDate'])} ${ev['endTime'] ?? ''}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.darkBlue, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Location: ${ev['location'] ?? '-'}  |  Organizer: ${ev['organizer']?.toString().isNotEmpty == true ? ev['organizer'] : '-'}',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
              ElevatedButton.icon(
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text('Export Selected (${_selectedEventIds.length})'),
                onPressed: _selectedEventIds.isEmpty
                    ? null
                    : () async {
                        Navigator.of(ctx).pop();
                        await _exportSelectedEvents();
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final usage = ent.apiUsageSummary;
    final calSummary = ent.calendarSummary;
    final events = ent.calendarEvents;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'REST API key management & RFC 5545 (.ics) calendar file export are active. '
              'Download your OMS calendar as an .ics file and manually import it into Google Calendar (no OAuth required).',
        ),
        if (ent.isLoading || _isExporting) const LinearProgressIndicator(),
        const SizedBox(height: 8),

        // A. REST API Keys (kept completely separate from Calendar Integrations)
        EnterpriseCard(
          title: 'REST API Keys (${ent.apiKeys.length})',
          subtitle: usage != null
              ? 'Total logged requests: ${usage['total_requests']} • Errors: ${usage['error_count']} • Active keys: ${usage['activeKeys']}'
              : 'Total logged requests: 0 • Errors: 0 • Active keys: 0',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadApiCalendarModule(officeId: widget.officeId),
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

        // B. Calendar Integrations (File-Based .ics Export & Manual Google Calendar Import)
        EnterpriseCard(
          title: 'Calendar Integrations (${events.length} Events)',
          subtitle: 'Download your OMS calendar as an .ics file and manually import it into Google Calendar.',
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CustomButton(
                label: 'Preview Calendar',
                icon: Icons.calendar_today_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => _openPreviewCalendarModal(events),
              ),
              CustomButton(
                label: 'Open Google Calendar',
                icon: Icons.open_in_new_rounded,
                onPressed: _openGoogleCalendar,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary metrics
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  MetricTile(
                    label: 'Total Calendar Events',
                    value: '${calSummary?['totalEvents'] ?? events.length}',
                    icon: Icons.event_rounded,
                  ),
                  MetricTile(
                    label: 'Upcoming Events',
                    value: '${calSummary?['upcomingEvents'] ?? 0}',
                    icon: Icons.upcoming_rounded,
                  ),
                  MetricTile(
                    label: 'Exported Calendar Files',
                    value: '${calSummary?['exportedFilesCount'] ?? 0}',
                    icon: Icons.file_download_done_rounded,
                  ),
                  MetricTile(
                    label: 'Last Export Date',
                    value: _fmtDisplayDate(calSummary?['lastExportAt']),
                    icon: Icons.history_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Export Actions
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Export All Events'),
                    onPressed: _isExporting ? null : _exportAllEvents,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_available_rounded, size: 18),
                    label: const Text('Export Upcoming Events'),
                    onPressed: _isExporting ? null : _exportUpcomingEvents,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.checklist_rounded, size: 18),
                    label: Text('Export Selected Events (${_selectedEventIds.length})'),
                    onPressed: _isExporting ? null : _exportSelectedEvents,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Date Range Export Panel
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Export by Date Range:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkBlue),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.date_range_rounded, size: 16),
                      label: Text(_startDate == null ? 'Start Date' : _fmtIsoDate(_startDate!)),
                      onPressed: () => _pickDate(isStart: true),
                    ),
                    const Text('to', style: TextStyle(color: AppColors.textSecondary)),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.date_range_rounded, size: 16),
                      label: Text(_endDate == null ? 'End Date' : _fmtIsoDate(_endDate!)),
                      onPressed: () => _pickDate(isStart: false),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.file_download_outlined, size: 17),
                      label: const Text('Export Date Range'),
                      onPressed: _isExporting ? null : _exportDateRangeEvents,
                    ),
                    if (_startDate != null || _endDate != null)
                      TextButton(
                        onPressed: () => setState(() {
                          _startDate = null;
                          _endDate = null;
                        }),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),

              if (_lastExportedPath != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.successGreen.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.successGreen, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Last exported .ics file: $_lastExportedPath — Ready to import into Google Calendar.',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Google Calendar Manual Import Instructions
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.25)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.menu_book_rounded, size: 18, color: AppColors.darkBlue),
                        SizedBox(width: 8),
                        Text(
                          'How to Import into Google Calendar',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.darkBlue),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Open Google Calendar.\n'
                      '2. Click the Settings icon.\n'
                      '3. Select Settings.\n'
                      '4. Open Import & Export.\n'
                      '5. Select Import.\n'
                      '6. Choose the downloaded .ics file.\n'
                      '7. Select the destination calendar.\n'
                      '8. Click Import.',
                      style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textPrimary),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'OMS does not automatically synchronize with Google Calendar. To update your Google Calendar, export and import the latest .ics file again.',
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.darkBlue),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
