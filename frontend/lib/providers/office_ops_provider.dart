import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/models/office_ops_models.dart';

/// Manages Employee Portal operations: Attendance, Leaves, Tasks, Meetings, Notices, and Reports.
class OfficeOpsProvider extends ChangeNotifier {
  final OmsApiService api;

  OfficeOpsProvider(this.api);

  OfficeDashboardSummaryModel? _summary;
  List<AttendanceModel> _attendanceHistory = [];
  List<LeaveRequestModel> _leaves = [];
  ReportsSummaryModel? _reportsSummary;
  bool _isLoading = false;
  String? _errorMessage;

  OfficeDashboardSummaryModel? get summary => _summary;
  List<AttendanceModel> get attendanceHistory =>
      List.unmodifiable(_attendanceHistory);
  List<LeaveRequestModel> get leaves => List.unmodifiable(_leaves);
  ReportsSummaryModel? get reportsSummary => _reportsSummary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadOfficeDashboard({String? officeId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _summary = await api.getOfficeDashboard(officeId: officeId);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkIn({String? officeId}) async {
    _errorMessage = null;
    try {
      await api.checkIn(officeId: officeId);
      await loadOfficeDashboard(officeId: officeId);
      await fetchAttendanceHistory();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> checkOut({String? officeId}) async {
    _errorMessage = null;
    try {
      await api.checkOut(officeId: officeId);
      await loadOfficeDashboard(officeId: officeId);
      await fetchAttendanceHistory();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchAttendanceHistory() async {
    try {
      _attendanceHistory = await api.listAttendance();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> fetchLeaves() async {
    try {
      _leaves = await api.listLeaves();
      notifyListeners();
    } catch (_) {}
  }

  Future<LeaveRequestModel?> applyLeave({
    required String officeId,
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    Uint8List? attachmentBytes,
    String? attachmentFilename,
  }) async {
    _errorMessage = null;
    try {
      var created = await api.applyLeave(
        officeId: officeId,
        leaveType: leaveType,
        startDate: startDate,
        endDate: endDate,
        reason: reason,
      );
      if (attachmentBytes != null && attachmentFilename != null) {
        created = await api.uploadLeaveAttachment(
            created.id, attachmentBytes, attachmentFilename);
      }
      _leaves = [created, ..._leaves];
      await loadOfficeDashboard(officeId: officeId);
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> createTask({
    required String officeId,
    required String title,
    String? description,
    String priority = 'Medium',
  }) async {
    _errorMessage = null;
    try {
      await api.createTask(
        officeId: officeId,
        title: title,
        description: description,
        priority: priority,
      );
      await loadOfficeDashboard(officeId: officeId);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleTaskStatus(
      String taskId, String nextStatus, String officeId) async {
    try {
      await api.updateTaskStatus(taskId, nextStatus);
      await loadOfficeDashboard(officeId: officeId);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadReportsSummary({
    required bool superAdmin,
    required String period,
    String? officeId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _reportsSummary = await api.getReportsSummary(
        superAdmin: superAdmin,
        period: period,
        officeId: officeId,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Uint8List?> exportReport({
    required String title,
    required String period,
    required bool superAdmin,
  }) async {
    try {
      return await api.exportReportCsv(
        title: title,
        period: period,
        superAdmin: superAdmin,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }
}
