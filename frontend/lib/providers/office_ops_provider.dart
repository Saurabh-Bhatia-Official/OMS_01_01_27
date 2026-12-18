import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/models/module_record_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages attendance, offline sync, shifts/roster, holidays, workspace config,
/// leaves, tasks, meetings, notices, media folders, reports, notifications, search, RBAC, and backups.
class OfficeOpsProvider extends ChangeNotifier {
  final ApiClient _api;

  OfficeOpsProvider(this._api) {
    _loadOfflineQueue();
  }

  OfficeDashboardSummaryModel? _dashboardSummary;
  List<AttendanceModel> _attendance = [];
  List<OfflinePunchModel> _offlinePunches = [];
  List<LeaveRequestModel> _leaves = [];
  List<TaskModel> _tasks = [];
  List<MeetingModel> _meetings = [];
  List<NoticeModel> _notices = [];
  List<MediaFileModel> _mediaFiles = [];
  List<String> _mediaFolders = [];
  ReportsSummaryModel? _reportsSummary;
  PunctualityReportModel? _punctualityReport;
  LeaveUtilizationReportModel? _leaveUtilizationReport;

  WorkspaceSettingsModel? _workspaceSettings;
  List<HolidayModel> _holidays = [];
  List<ShiftDefinitionModel> _shifts = [];
  List<ShiftRosterModel> _roster = [];
  List<AppNotificationModel> _notifications = [];
  int _unreadNotificationsCount = 0;
  List<GlobalSearchHitModel> _searchHits = [];
  List<RolePermissionModel> _rolePermissions = [];
  List<SystemBackupModel> _backups = [];
  List<ModuleRecordModel> _moduleRecords = [];

  bool _isLoading = false;
  String? _lastError;

  OfficeDashboardSummaryModel? get dashboardSummary => _dashboardSummary;
  List<AttendanceModel> get attendance => List.unmodifiable(_attendance);
  List<OfflinePunchModel> get offlinePunches =>
      List.unmodifiable(_offlinePunches);
  List<LeaveRequestModel> get leaves => List.unmodifiable(_leaves);
  List<TaskModel> get tasks => List.unmodifiable(_tasks);
  List<MeetingModel> get meetings => List.unmodifiable(_meetings);
  List<NoticeModel> get notices => List.unmodifiable(_notices);
  List<MediaFileModel> get mediaFiles => List.unmodifiable(_mediaFiles);
  List<String> get mediaFolders => List.unmodifiable(_mediaFolders);
  ReportsSummaryModel? get reportsSummary => _reportsSummary;
  PunctualityReportModel? get punctualityReport => _punctualityReport;
  LeaveUtilizationReportModel? get leaveUtilizationReport =>
      _leaveUtilizationReport;

  WorkspaceSettingsModel? get workspaceSettings => _workspaceSettings;
  List<HolidayModel> get holidays => List.unmodifiable(_holidays);
  List<ShiftDefinitionModel> get shifts => List.unmodifiable(_shifts);
  List<ShiftRosterModel> get roster => List.unmodifiable(_roster);
  List<AppNotificationModel> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadNotificationsCount => _unreadNotificationsCount;
  List<GlobalSearchHitModel> get searchHits => List.unmodifiable(_searchHits);
  List<RolePermissionModel> get rolePermissions =>
      List.unmodifiable(_rolePermissions);
  List<SystemBackupModel> get backups => List.unmodifiable(_backups);
  List<ModuleRecordModel> get moduleRecords =>
      List.unmodifiable(_moduleRecords);

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // --- Offline Punch Queue (Module 47) ---
  Future<void> _loadOfflineQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.prefOfflinePunches);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        _offlinePunches = decoded
            .whereType<Map<String, dynamic>>()
            .map(OfflinePunchModel.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveOfflineQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.prefOfflinePunches,
        jsonEncode(_offlinePunches.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> queueOfflinePunch({
    required String officeId,
    required String action,
    double? latitude,
    double? longitude,
    String punchMethod = 'OFFLINE',
    String? biometricDeviceId,
  }) async {
    final now = DateTime.now().toUtc();
    final punch = OfflinePunchModel(
      clientPunchId: 'offpunch-${now.microsecondsSinceEpoch}',
      officeId: officeId,
      action: action,
      workDate: now.toIso8601String().split('T').first,
      timestamp: now.toIso8601String(),
      latitude: latitude,
      longitude: longitude,
      punchMethod: punchMethod,
      biometricDeviceId: biometricDeviceId,
    );
    _offlinePunches = [..._offlinePunches, punch];
    await _saveOfflineQueue();
    notifyListeners();
  }

  Future<int?> syncOfflinePunches({String? officeId}) async {
    if (_offlinePunches.isEmpty) return 0;
    _lastError = null;
    try {
      final data = await _api.post('/api/office-ops/attendance/sync', body: {
        'punches': _offlinePunches.map((p) => p.toJson()).toList(),
      }) as Map<String, dynamic>;
      final synced = (data['syncedCount'] as num?)?.toInt() ?? 0;
      _offlinePunches = [];
      await _saveOfflineQueue();
      await loadOfficeDashboard(officeId: officeId);
      await loadMyAttendance();
      return synced;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  // --- Office Dashboard & Attendance ---
  Future<void> loadOfficeDashboard({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final data = await _api.get('/api/office-ops/dashboard', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
      if (data is Map<String, dynamic>) {
        _dashboardSummary = OfficeDashboardSummaryModel.fromJson(data);
        _tasks = _dashboardSummary!.pendingTasks;
        _meetings = _dashboardSummary!.upcomingMeetings;
        _notices = _dashboardSummary!.recentNotices;
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkIn({
    String? officeId,
    double? latitude,
    double? longitude,
    String punchMethod = 'MANUAL',
    String? biometricDeviceId,
  }) async {
    _lastError = null;
    try {
      await _api.post('/api/office-ops/attendance/check-in', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'punchMethod': punchMethod,
        if (biometricDeviceId != null) 'biometricDeviceId': biometricDeviceId,
      });
      await loadOfficeDashboard(officeId: officeId);
      await loadMyAttendance();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 0) {
        await queueOfflinePunch(
          officeId: officeId ?? 'off-1',
          action: 'CHECK_IN',
          latitude: latitude,
          longitude: longitude,
          punchMethod: punchMethod,
          biometricDeviceId: biometricDeviceId,
        );
        _lastError =
            'Network unavailable — check-in cached offline for sync.';
      } else {
        _lastError = e.message;
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> checkOut({String? officeId}) async {
    _lastError = null;
    try {
      await _api.post('/api/office-ops/attendance/check-out', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
      await loadOfficeDashboard(officeId: officeId);
      await loadMyAttendance();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 0) {
        await queueOfflinePunch(
          officeId: officeId ?? 'off-1',
          action: 'CHECK_OUT',
        );
        _lastError =
            'Network unavailable — check-out cached offline for sync.';
      } else {
        _lastError = e.message;
      }
      notifyListeners();
      return false;
    }
  }

  Future<void> loadMyAttendance() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/attendance',
          queryParams: {'page': 0, 'size': 30});
      if (data is Map<String, dynamic>) {
        _attendance = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AttendanceModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAllAttendance({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/attendance/all', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 50,
      });
      if (data is Map<String, dynamic>) {
        _attendance = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AttendanceModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Workspace Settings & Holiday Calendar (Modules 02, 07, 46) ---
  Future<void> loadWorkspaceSettings({String? officeId}) async {
    try {
      final data = await _api.get('/api/workspace/settings', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
      if (data is Map<String, dynamic>) {
        _workspaceSettings = WorkspaceSettingsModel.fromJson(data);
        notifyListeners();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    }
  }

  Future<bool> saveWorkspaceSettings({
    String? officeId,
    required String organizationName,
    required String workingDays,
    required String weekendDays,
    required String defaultShiftStart,
    required String defaultShiftEnd,
    required int gracePeriodMinutes,
    required int halfDayThresholdMinutes,
    required int defaultCasualLeaves,
    required int defaultSickLeaves,
    required int backupRetentionDays,
    required bool autoDailyBackup,
  }) async {
    _lastError = null;
    try {
      final data = await _api.put('/api/workspace/settings', body: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'organizationName': organizationName,
        'workingDays': workingDays,
        'weekendDays': weekendDays,
        'defaultShiftStart': defaultShiftStart,
        'defaultShiftEnd': defaultShiftEnd,
        'gracePeriodMinutes': gracePeriodMinutes,
        'halfDayThresholdMinutes': halfDayThresholdMinutes,
        'defaultCasualLeaves': defaultCasualLeaves,
        'defaultSickLeaves': defaultSickLeaves,
        'backupRetentionDays': backupRetentionDays,
        'autoDailyBackup': autoDailyBackup,
      }) as Map<String, dynamic>;
      _workspaceSettings = WorkspaceSettingsModel.fromJson(data);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadHolidays({String? officeId}) async {
    try {
      final data = await _api.get('/api/workspace/holidays', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
      if (data is List) {
        _holidays = data
            .whereType<Map<String, dynamic>>()
            .map(HolidayModel.fromJson)
            .toList();
        notifyListeners();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    }
  }

  Future<HolidayModel?> createHoliday({
    String? officeId,
    required String holidayDate,
    required String name,
    String holidayType = 'Public',
    String? description,
    bool optional = false,
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/workspace/holidays', body: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'holidayDate': holidayDate,
        'name': name,
        'holidayType': holidayType,
        if (description != null && description.isNotEmpty)
          'description': description,
        'optional': optional,
      }) as Map<String, dynamic>;
      final created = HolidayModel.fromJson(data);
      _holidays = [..._holidays, created];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteHoliday(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/workspace/holidays/$id');
      _holidays = _holidays.where((h) => h.id != id).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Shift & Roster Management (Module 06) ---
  Future<void> loadShiftsAndRoster({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/workspace/shifts', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
        _api.get('/api/workspace/roster', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
      ]);
      if (res[0] is List) {
        _shifts = (res[0] as List)
            .whereType<Map<String, dynamic>>()
            .map(ShiftDefinitionModel.fromJson)
            .toList();
      }
      if (res[1] is List) {
        _roster = (res[1] as List)
            .whereType<Map<String, dynamic>>()
            .map(ShiftRosterModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ShiftDefinitionModel?> createShift({
    String? officeId,
    required String name,
    required String shiftType,
    required String startTime,
    required String endTime,
    int gracePeriodMinutes = 15,
    int halfDayThresholdMinutes = 120,
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/workspace/shifts', body: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'name': name,
        'shiftType': shiftType,
        'startTime': startTime,
        'endTime': endTime,
        'gracePeriodMinutes': gracePeriodMinutes,
        'halfDayThresholdMinutes': halfDayThresholdMinutes,
        'active': true,
      }) as Map<String, dynamic>;
      final created = ShiftDefinitionModel.fromJson(data);
      _shifts = [created, ..._shifts];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteShift(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/workspace/shifts/$id');
      _shifts = _shifts.where((s) => s.id != id).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<ShiftRosterModel?> assignRoster({
    required String officeId,
    required String employeeId,
    required String shiftId,
    required String rosterDate,
    String coverageStatus = 'Scheduled',
    String? notes,
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/workspace/roster', body: {
        'officeId': officeId,
        'employeeId': employeeId,
        'shiftId': shiftId,
        'rosterDate': rosterDate,
        'coverageStatus': coverageStatus,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      }) as Map<String, dynamic>;
      final created = ShiftRosterModel.fromJson(data);
      _roster = [created, ..._roster];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteRoster(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/workspace/roster/$id');
      _roster = _roster.where((r) => r.id != id).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Leaves ---
  Future<void> loadMyLeaves() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api
          .get('/api/office-ops/leaves', queryParams: {'page': 0, 'size': 50});
      if (data is Map<String, dynamic>) {
        _leaves = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(LeaveRequestModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAllLeaves({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/leaves/all', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 50,
      });
      if (data is Map<String, dynamic>) {
        _leaves = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(LeaveRequestModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<LeaveRequestModel?> applyLeave({
    required String officeId,
    required String leaveType,
    required String startDate,
    required String endDate,
    required String reason,
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/office-ops/leaves', body: {
        'officeId': officeId,
        'leaveType': leaveType,
        'startDate': startDate,
        'endDate': endDate,
        'reason': reason,
      }) as Map<String, dynamic>;
      final created = LeaveRequestModel.fromJson(data);
      _leaves = [created, ..._leaves];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateLeaveStatus(String leaveId, String status) async {
    _lastError = null;
    try {
      final data = await _api.patch('/api/office-ops/leaves/$leaveId/status',
          body: {'status': status}) as Map<String, dynamic>;
      final updated = LeaveRequestModel.fromJson(data);
      _leaves = _leaves.map((l) => l.id == updated.id ? updated : l).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Tasks ---
  Future<void> loadTasks({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/tasks', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 50,
      });
      if (data is Map<String, dynamic>) {
        _tasks = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(TaskModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TaskModel?> createTask({
    required String officeId,
    required String title,
    String? description,
    String? dueDate,
    String priority = 'Medium',
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/office-ops/tasks', body: {
        'officeId': officeId,
        'title': title,
        if (description != null && description.isNotEmpty)
          'description': description,
        if (dueDate != null && dueDate.isNotEmpty) 'dueDate': dueDate,
        'priority': priority,
      }) as Map<String, dynamic>;
      final created = TaskModel.fromJson(data);
      _tasks = [created, ..._tasks];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateTaskStatus(String taskId, String status) async {
    _lastError = null;
    try {
      final data = await _api.patch('/api/office-ops/tasks/$taskId/status',
          body: {'status': status}) as Map<String, dynamic>;
      final updated = TaskModel.fromJson(data);
      _tasks = _tasks.map((t) => t.id == updated.id ? updated : t).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(String taskId) async {
    _lastError = null;
    try {
      await _api.delete('/api/office-ops/tasks/$taskId');
      _tasks = _tasks.where((t) => t.id != taskId).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Meetings (Module 09) ---
  Future<void> loadMeetings({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/meetings', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 50,
      });
      if (data is Map<String, dynamic>) {
        _meetings = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(MeetingModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MeetingModel?> createMeeting({
    required String officeId,
    required String title,
    required String timeSlot,
    required String locationOrDetail,
    required String meetingDate,
    bool highlighted = false,
    String meetingType = 'In-Person',
    String? videoLink,
    String? participants,
    int reminderMinutes = 15,
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/office-ops/meetings', body: {
        'officeId': officeId,
        'title': title,
        'timeSlot': timeSlot,
        'locationOrDetail': locationOrDetail,
        'meetingDate': meetingDate,
        'highlighted': highlighted,
        'meetingType': meetingType,
        if (videoLink != null && videoLink.isNotEmpty) 'videoLink': videoLink,
        if (participants != null && participants.isNotEmpty)
          'participants': participants,
        'reminderMinutes': reminderMinutes,
      }) as Map<String, dynamic>;
      final created = MeetingModel.fromJson(data);
      _meetings = [..._meetings, created];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteMeeting(String meetingId) async {
    _lastError = null;
    try {
      await _api.delete('/api/office-ops/meetings/$meetingId');
      _meetings = _meetings.where((m) => m.id != meetingId).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Notices (Module 10) ---
  Future<void> loadNotices({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/office-ops/notices', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 50,
      });
      if (data is Map<String, dynamic>) {
        _notices = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(NoticeModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<NoticeModel?> createNotice({
    String? officeId,
    required String title,
    required String detail,
    String category = 'General',
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/office-ops/notices', body: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'title': title,
        'detail': detail,
        'category': category,
      }) as Map<String, dynamic>;
      final created = NoticeModel.fromJson(data);
      _notices = [created, ..._notices];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteNotice(String noticeId) async {
    _lastError = null;
    try {
      await _api.delete('/api/office-ops/notices/$noticeId');
      _notices = _notices.where((n) => n.id != noticeId).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Media & Folder Repository (Module 11) ---
  Future<void> loadMedia({
    String fileType = 'All',
    String folder = 'All',
    String search = '',
  }) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/media', queryParams: {
          'fileType': fileType,
          'folder': folder,
          if (search.isNotEmpty) 'search': search,
          'page': 0,
          'size': 50,
        }),
        _api.get('/api/media/folders'),
      ]);
      if (res[0] is Map<String, dynamic>) {
        _mediaFiles = (res[0]['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(MediaFileModel.fromJson)
            .toList();
      }
      if (res[1] is List) {
        _mediaFolders = (res[1] as List).map((e) => e.toString()).toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MediaFileModel?> uploadMedia({
    required bool isImage,
    required List<int> bytes,
    required String filename,
    String? folder,
    String entityType = 'GENERAL',
    String? entityId,
  }) async {
    _lastError = null;
    try {
      final path =
          isImage ? '/api/media/upload/image' : '/api/media/upload/document';
      final data = await _api.multipart(
        'POST',
        path,
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
        queryParams: {
          if (folder != null && folder.isNotEmpty) 'folder': folder,
          'entityType': entityType,
          if (entityId != null && entityId.isNotEmpty) 'entityId': entityId,
        },
      ) as Map<String, dynamic>;
      final created = MediaFileModel.fromJson(data);
      _mediaFiles = [created, ..._mediaFiles];
      if (created.folder != null && !_mediaFolders.contains(created.folder)) {
        _mediaFolders = [..._mediaFolders, created.folder!];
      }
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteMedia(String mediaId) async {
    _lastError = null;
    try {
      await _api.delete('/api/media/$mediaId');
      _mediaFiles = _mediaFiles.where((m) => m.id != mediaId).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Operational Reports + PDF + Punctuality + Leave Utilization (Module 14) ---
  Future<void> loadReports({
    required bool superAdmin,
    required String period,
    String? officeId,
  }) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/reports/summary', queryParams: {
          'superAdmin': superAdmin,
          'period': period,
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
        _api.get('/api/reports/punctuality', queryParams: {
          'period': period,
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
        _api.get('/api/reports/leave-utilization', queryParams: {
          'period': period,
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
      ]);
      if (res[0] is Map<String, dynamic>) {
        _reportsSummary =
            ReportsSummaryModel.fromJson(res[0] as Map<String, dynamic>);
      }
      if (res[1] is Map<String, dynamic>) {
        _punctualityReport =
            PunctualityReportModel.fromJson(res[1] as Map<String, dynamic>);
      }
      if (res[2] is Map<String, dynamic>) {
        _leaveUtilizationReport =
            LeaveUtilizationReportModel.fromJson(res[2] as Map<String, dynamic>);
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> exportCsvReport({
    required String title,
    required String period,
    required bool superAdmin,
  }) async {
    _lastError = null;
    try {
      return await _api.getText('/api/reports/export', queryParams: {
        'title': title,
        'period': period,
        'superAdmin': superAdmin,
      });
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<List<int>?> exportPdfReport({
    required String title,
    required String period,
    required bool superAdmin,
    String? officeId,
  }) async {
    _lastError = null;
    try {
      return await _api.getBytes('/api/reports/export/pdf', queryParams: {
        'title': title,
        'period': period,
        'superAdmin': superAdmin,
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  // --- Notifications & Global Search (Module 15) ---
  Future<void> loadNotifications() async {
    try {
      final data = await _api.get('/api/notifications');
      if (data is Map<String, dynamic>) {
        _unreadNotificationsCount =
            (data['unreadCount'] as num?)?.toInt() ?? 0;
        _notifications = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AppNotificationModel.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await _api.patch('/api/notifications/$id/read');
      await loadNotifications();
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await _api.post('/api/notifications/read-all');
      _unreadNotificationsCount = 0;
      _notifications = _notifications
          .map((n) => AppNotificationModel(
                id: n.id,
                title: n.title,
                message: n.message,
                category: n.category,
                read: true,
                referenceType: n.referenceType,
                referenceId: n.referenceId,
                createdAt: n.createdAt,
              ))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<List<GlobalSearchHitModel>> globalSearch(String query) async {
    _lastError = null;
    try {
      final data = await _api.get('/api/search', queryParams: {'q': query});
      if (data is Map<String, dynamic>) {
        _searchHits = (data['hits'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(GlobalSearchHitModel.fromJson)
            .toList();
        notifyListeners();
        return _searchHits;
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    }
    return const [];
  }

  // --- RBAC Permissions Matrix (Module 16) ---
  Future<void> loadRbacPermissions() async {
    try {
      final data = await _api.get('/api/rbac/permissions');
      if (data is List) {
        _rolePermissions = data
            .whereType<Map<String, dynamic>>()
            .map(RolePermissionModel.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> saveRolePermissions(
      String roleName, bool custom, List<RolePermissionModel> perms) async {
    _lastError = null;
    try {
      final data = await _api.put('/api/rbac/permissions', body: {
        'roleName': roleName,
        'custom': custom,
        'permissions': perms.map((p) => p.toUpdateJson()).toList(),
      });
      if (data is List) {
        await loadRbacPermissions();
      }
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- System Backups & Point-in-Time Restore (Module 46) ---
  Future<void> loadBackups() async {
    try {
      final data = await _api.get('/api/backups');
      if (data is List) {
        _backups = data
            .whereType<Map<String, dynamic>>()
            .map(SystemBackupModel.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<SystemBackupModel?> createBackup() async {
    _lastError = null;
    try {
      final data = await _api.post('/api/backups') as Map<String, dynamic>;
      final created = SystemBackupModel.fromJson(data);
      _backups = [created, ..._backups];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> restoreBackup(String backupId) async {
    _lastError = null;
    try {
      await _api.post('/api/backups/$backupId/restore');
      await loadWorkspaceSettings();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- MVP CRUD framework for remaining OMS checklist modules ---
  Future<void> loadModuleRecords({
    required String moduleKey,
    String? officeId,
  }) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final data = await _api.get('/api/module-records', queryParams: {
        'moduleKey': moduleKey,
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
      if (data is List) {
        _moduleRecords = data
            .whereType<Map<String, dynamic>>()
            .map(ModuleRecordModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ModuleRecordModel?> createModuleRecord(
    ModuleRecordModel record,
  ) async {
    _lastError = null;
    try {
      final data = await _api.post(
        '/api/module-records',
        body: record.toJson(),
      ) as Map<String, dynamic>;
      final created = ModuleRecordModel.fromJson(data);
      _moduleRecords = [created, ..._moduleRecords];
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateModuleRecord(ModuleRecordModel record) async {
    _lastError = null;
    try {
      final data = await _api.put(
        '/api/module-records/${record.id}',
        body: record.toJson(),
      ) as Map<String, dynamic>;
      final updated = ModuleRecordModel.fromJson(data);
      _moduleRecords =
          _moduleRecords.map((item) => item.id == record.id ? updated : item).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteModuleRecord(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/module-records/$id');
      _moduleRecords = _moduleRecords.where((item) => item.id != id).toList();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  // --- Specialized partial-module APIs ---
  Future<List<Map<String, dynamic>>> loadSpecializedRecords(
    String module, {
    String? officeId,
    String? userId,
  }) async {
    _lastError = null;
    try {
      final data = await _api.get('/api/partial-modules/$module',
          queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            if (userId != null && userId.isNotEmpty) 'userId': userId,
          });
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
    }
    return const [];
  }

  Future<Map<String, dynamic>?> createSpecializedRecord(
    String module,
    Map<String, dynamic> body,
  ) async {
    _lastError = null;
    try {
      final data = await _api.post(
        '/api/partial-modules/$module',
        body: body,
      ) as Map<String, dynamic>;
      notifyListeners();
      return data;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateSpecializedRecord(
    String module,
    String id,
    Map<String, dynamic> body,
  ) async {
    _lastError = null;
    try {
      await _api.put('/api/partial-modules/$module/$id', body: body);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSpecializedRecord(String module, String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/partial-modules/$module/$id');
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> revokeSession(String id) async {
    _lastError = null;
    try {
      await _api.post('/api/partial-modules/sessions/$id/revoke');
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }
}
