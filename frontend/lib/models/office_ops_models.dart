import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/office_model.dart';

class AttendanceModel {
  final String id;
  final DateTime workDate;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String status;
  final String? notes;

  const AttendanceModel({
    required this.id,
    required this.workDate,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.notes,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      workDate: DateTime.tryParse(json['workDate']?.toString() ?? '') ?? DateTime.now(),
      checkInTime: json['checkInTime'] != null
          ? DateTime.tryParse(json['checkInTime'].toString())?.toLocal()
          : null,
      checkOutTime: json['checkOutTime'] != null
          ? DateTime.tryParse(json['checkOutTime'].toString())?.toLocal()
          : null,
      status: json['status']?.toString() ?? 'Present',
      notes: json['notes']?.toString(),
    );
  }
}

class LeaveBalanceModel {
  final int casualUsed;
  final int casualTotal;
  final int sickUsed;
  final int sickTotal;

  const LeaveBalanceModel({
    required this.casualUsed,
    required this.casualTotal,
    required this.sickUsed,
    required this.sickTotal,
  });

  factory LeaveBalanceModel.fromJson(Map<String, dynamic> json) {
    return LeaveBalanceModel(
      casualUsed: (json['casualUsed'] as num?)?.toInt() ?? 0,
      casualTotal: (json['casualTotal'] as num?)?.toInt() ?? 10,
      sickUsed: (json['sickUsed'] as num?)?.toInt() ?? 0,
      sickTotal: (json['sickTotal'] as num?)?.toInt() ?? 6,
    );
  }
}

class LeaveRequestModel {
  final String id;
  final String officeId;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final int daysCount;
  final String reason;
  final String status;
  final String? attachmentUrl;
  final String? attachmentPublicId;

  const LeaveRequestModel({
    required this.id,
    required this.officeId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.reason,
    required this.status,
    this.attachmentUrl,
    this.attachmentPublicId,
  });

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      leaveType: json['leaveType']?.toString() ?? 'Casual Leave',
      startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ?? DateTime.now(),
      endDate: DateTime.tryParse(json['endDate']?.toString() ?? '') ?? DateTime.now(),
      daysCount: (json['daysCount'] as num?)?.toInt() ?? 1,
      reason: json['reason']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
      attachmentUrl: json['attachmentUrl']?.toString(),
      attachmentPublicId: json['attachmentPublicId']?.toString(),
    );
  }
}

class OfficeTaskModel {
  final String id;
  final String officeId;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final String priority;
  final String status;

  const OfficeTaskModel({
    required this.id,
    required this.officeId,
    required this.title,
    this.description,
    this.dueDate,
    required this.priority,
    required this.status,
  });

  factory OfficeTaskModel.fromJson(Map<String, dynamic> json) {
    return OfficeTaskModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'].toString())
          : null,
      priority: json['priority']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Pending',
    );
  }
}

class OfficeMeetingModel {
  final String id;
  final String officeId;
  final String title;
  final String timeSlot;
  final String locationOrDetail;
  final DateTime meetingDate;
  final bool highlighted;

  const OfficeMeetingModel({
    required this.id,
    required this.officeId,
    required this.title,
    required this.timeSlot,
    required this.locationOrDetail,
    required this.meetingDate,
    required this.highlighted,
  });

  factory OfficeMeetingModel.fromJson(Map<String, dynamic> json) {
    return OfficeMeetingModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      timeSlot: json['timeSlot']?.toString() ?? '',
      locationOrDetail: json['locationOrDetail']?.toString() ?? '',
      meetingDate: DateTime.tryParse(json['meetingDate']?.toString() ?? '') ?? DateTime.now(),
      highlighted: json['highlighted'] as bool? ?? false,
    );
  }
}

class OfficeNoticeModel {
  final String id;
  final String? officeId;
  final String title;
  final String detail;
  final String? attachmentUrl;
  final DateTime publishedAt;

  const OfficeNoticeModel({
    required this.id,
    this.officeId,
    required this.title,
    required this.detail,
    this.attachmentUrl,
    required this.publishedAt,
  });

  factory OfficeNoticeModel.fromJson(Map<String, dynamic> json) {
    return OfficeNoticeModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString(),
      title: json['title']?.toString() ?? '',
      detail: json['detail']?.toString() ?? '',
      attachmentUrl: json['attachmentUrl']?.toString(),
      publishedAt: DateTime.tryParse(json['publishedAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class OfficeDashboardSummaryModel {
  final String officeId;
  final String officeName;
  final AttendanceModel? todayAttendance;
  final int attendancePercentage;
  final LeaveBalanceModel leaveBalance;
  final List<OfficeTaskModel> pendingTasks;
  final List<OfficeMeetingModel> upcomingMeetings;
  final List<OfficeNoticeModel> recentNotices;

  const OfficeDashboardSummaryModel({
    required this.officeId,
    required this.officeName,
    this.todayAttendance,
    required this.attendancePercentage,
    required this.leaveBalance,
    required this.pendingTasks,
    required this.upcomingMeetings,
    required this.recentNotices,
  });

  factory OfficeDashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    return OfficeDashboardSummaryModel(
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString() ?? '',
      todayAttendance: json['todayAttendance'] != null
          ? AttendanceModel.fromJson(json['todayAttendance'] as Map<String, dynamic>)
          : null,
      attendancePercentage: (json['attendancePercentage'] as num?)?.toInt() ?? 0,
      leaveBalance: json['leaveBalance'] != null
          ? LeaveBalanceModel.fromJson(json['leaveBalance'] as Map<String, dynamic>)
          : const LeaveBalanceModel(casualUsed: 0, casualTotal: 10, sickUsed: 0, sickTotal: 6),
      pendingTasks: (json['pendingTasks'] as List<dynamic>? ?? [])
          .map((e) => OfficeTaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      upcomingMeetings: (json['upcomingMeetings'] as List<dynamic>? ?? [])
          .map((e) => OfficeMeetingModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentNotices: (json['recentNotices'] as List<dynamic>? ?? [])
          .map((e) => OfficeNoticeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SuperAdminDashboardModel {
  final int totalOffices;
  final int activeOffices;
  final int totalUsers;
  final int totalEmployees;
  final int totalRecords;
  final String systemUptime;
  final List<OfficeModel> topOffices;
  final List<ActivityModel> recentActivities;

  const SuperAdminDashboardModel({
    required this.totalOffices,
    required this.activeOffices,
    required this.totalUsers,
    required this.totalEmployees,
    required this.totalRecords,
    required this.systemUptime,
    required this.topOffices,
    required this.recentActivities,
  });

  factory SuperAdminDashboardModel.fromJson(Map<String, dynamic> json) {
    return SuperAdminDashboardModel(
      totalOffices: (json['totalOffices'] as num?)?.toInt() ?? 0,
      activeOffices: (json['activeOffices'] as num?)?.toInt() ?? 0,
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      totalEmployees: (json['totalEmployees'] as num?)?.toInt() ?? 0,
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      systemUptime: json['systemUptime']?.toString() ?? '99%',
      topOffices: (json['topOffices'] as List<dynamic>? ?? [])
          .map((e) => OfficeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentActivities: (json['recentActivities'] as List<dynamic>? ?? [])
          .map((e) => ActivityModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ReportsSummaryModel {
  final String period;
  final bool superAdmin;
  final List<({String label, double progress, String countLabel})> breakdown;
  final List<({String title, String description, String category})> availableReports;

  const ReportsSummaryModel({
    required this.period,
    required this.superAdmin,
    required this.breakdown,
    required this.availableReports,
  });

  factory ReportsSummaryModel.fromJson(Map<String, dynamic> json) {
    return ReportsSummaryModel(
      period: json['period']?.toString() ?? 'This Month',
      superAdmin: json['superAdmin'] as bool? ?? true,
      breakdown: (json['breakdown'] as List<dynamic>? ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return (
          label: m['label']?.toString() ?? '',
          progress: (m['progress'] as num?)?.toDouble() ?? 0.0,
          countLabel: m['countLabel']?.toString() ?? '',
        );
      }).toList(),
      availableReports: (json['availableReports'] as List<dynamic>? ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return (
          title: m['title']?.toString() ?? '',
          description: m['description']?.toString() ?? '',
          category: m['category']?.toString() ?? '',
        );
      }).toList(),
    );
  }
}
