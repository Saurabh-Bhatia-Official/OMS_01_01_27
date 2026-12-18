import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/office_model.dart';

class AttendanceModel {
  final String id;
  final String workDate;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String status;
  final String? notes;
  final String? userId;
  final String? userName;
  final String? officeId;
  final String? officeName;
  final int lateMinutes;
  final String syncSource;

  const AttendanceModel({
    required this.id,
    required this.workDate,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.notes,
    this.userId,
    this.userName,
    this.officeId,
    this.officeName,
    this.lateMinutes = 0,
    this.syncSource = 'ONLINE',
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      workDate: json['workDate']?.toString() ?? '',
      checkInTime: json['checkInTime'] != null
          ? DateTime.tryParse(json['checkInTime'].toString())?.toLocal()
          : null,
      checkOutTime: json['checkOutTime'] != null
          ? DateTime.tryParse(json['checkOutTime'].toString())?.toLocal()
          : null,
      status: json['status']?.toString() ?? 'Present',
      notes: json['notes']?.toString(),
      userId: json['userId']?.toString(),
      userName: json['userName']?.toString(),
      officeId: json['officeId']?.toString(),
      officeName: json['officeName']?.toString(),
      lateMinutes: (json['lateMinutes'] as num?)?.toInt() ?? 0,
      syncSource: json['syncSource']?.toString() ?? 'ONLINE',
    );
  }
}

class OfflinePunchModel {
  final String clientPunchId;
  final String officeId;
  final String action; // CHECK_IN or CHECK_OUT
  final String workDate;
  final String timestamp;
  final double? latitude;
  final double? longitude;
  final String? ipAddress;
  final String punchMethod;
  final String? biometricDeviceId;

  const OfflinePunchModel({
    required this.clientPunchId,
    required this.officeId,
    required this.action,
    required this.workDate,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.ipAddress,
    this.punchMethod = 'OFFLINE',
    this.biometricDeviceId,
  });

  factory OfflinePunchModel.fromJson(Map<String, dynamic> json) {
    return OfflinePunchModel(
      clientPunchId: json['clientPunchId']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      action: json['action']?.toString() ?? 'CHECK_IN',
      workDate: json['workDate']?.toString() ?? '',
      timestamp: json['timestamp']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      ipAddress: json['ipAddress']?.toString(),
      punchMethod: json['punchMethod']?.toString() ?? 'OFFLINE',
      biometricDeviceId: json['biometricDeviceId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'clientPunchId': clientPunchId,
        'officeId': officeId,
        'action': action,
        'workDate': workDate,
        'timestamp': timestamp,
        'latitude': latitude,
        'longitude': longitude,
        'ipAddress': ipAddress,
        'punchMethod': punchMethod,
        'biometricDeviceId': biometricDeviceId,
      };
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
  final String? officeName;
  final String? userId;
  final String? userName;
  final String leaveType;
  final String startDate;
  final String endDate;
  final int daysCount;
  final String reason;
  final String status;
  final String? attachmentUrl;
  final String? attachmentPublicId;
  final DateTime createdAt;

  const LeaveRequestModel({
    required this.id,
    required this.officeId,
    this.officeName,
    this.userId,
    this.userName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.reason,
    required this.status,
    this.attachmentUrl,
    this.attachmentPublicId,
    required this.createdAt,
  });

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString(),
      userId: json['userId']?.toString(),
      userName: json['userName']?.toString(),
      leaveType: json['leaveType']?.toString() ?? 'Casual Leave',
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      daysCount: (json['daysCount'] as num?)?.toInt() ?? 1,
      reason: json['reason']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
      attachmentUrl: json['attachmentUrl']?.toString(),
      attachmentPublicId: json['attachmentPublicId']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}

class TaskModel {
  final String id;
  final String officeId;
  final String? officeName;
  final String? assignedToName;
  final String title;
  final String? description;
  final String? dueDate;
  final String priority;
  final String status;
  final DateTime createdAt;

  const TaskModel({
    required this.id,
    required this.officeId,
    this.officeName,
    this.assignedToName,
    required this.title,
    this.description,
    this.dueDate,
    required this.priority,
    required this.status,
    required this.createdAt,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString(),
      assignedToName: json['assignedToName']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      dueDate: json['dueDate']?.toString(),
      priority: json['priority']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Pending',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}

class MeetingModel {
  final String id;
  final String officeId;
  final String? officeName;
  final String title;
  final String timeSlot;
  final String locationOrDetail;
  final String meetingDate;
  final bool highlighted;
  final String meetingType;
  final String? videoLink;
  final String? participants;
  final int participantCount;
  final int reminderMinutes;

  const MeetingModel({
    required this.id,
    required this.officeId,
    this.officeName,
    required this.title,
    required this.timeSlot,
    required this.locationOrDetail,
    required this.meetingDate,
    required this.highlighted,
    this.meetingType = 'In-Person',
    this.videoLink,
    this.participants,
    this.participantCount = 0,
    this.reminderMinutes = 15,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    return MeetingModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString(),
      title: json['title']?.toString() ?? '',
      timeSlot: json['timeSlot']?.toString() ?? '',
      locationOrDetail: json['locationOrDetail']?.toString() ?? '',
      meetingDate: json['meetingDate']?.toString() ?? '',
      highlighted: json['highlighted'] as bool? ?? false,
      meetingType: json['meetingType']?.toString() ?? 'In-Person',
      videoLink: json['videoLink']?.toString(),
      participants: json['participants']?.toString(),
      participantCount: (json['participantCount'] as num?)?.toInt() ?? 0,
      reminderMinutes: (json['reminderMinutes'] as num?)?.toInt() ?? 15,
    );
  }
}

class NoticeModel {
  final String id;
  final String? officeId;
  final String? officeName;
  final String title;
  final String detail;
  final String category;
  final String? attachmentUrl;
  final String? attachmentPublicId;
  final DateTime publishedAt;

  const NoticeModel({
    required this.id,
    this.officeId,
    this.officeName,
    required this.title,
    required this.detail,
    this.category = 'General',
    this.attachmentUrl,
    this.attachmentPublicId,
    required this.publishedAt,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> json) {
    return NoticeModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString(),
      officeName: json['officeName']?.toString(),
      title: json['title']?.toString() ?? '',
      detail: json['detail']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      attachmentUrl: json['attachmentUrl']?.toString(),
      attachmentPublicId: json['attachmentPublicId']?.toString(),
      publishedAt: json['publishedAt'] != null
          ? DateTime.tryParse(json['publishedAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}

class OfficeDashboardSummaryModel {
  final String officeId;
  final String officeName;
  final AttendanceModel? todayAttendance;
  final int attendancePercentage;
  final LeaveBalanceModel leaveBalance;
  final List<TaskModel> pendingTasks;
  final List<MeetingModel> upcomingMeetings;
  final List<NoticeModel> recentNotices;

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
      todayAttendance: json['todayAttendance'] is Map<String, dynamic>
          ? AttendanceModel.fromJson(
              json['todayAttendance'] as Map<String, dynamic>)
          : null,
      attendancePercentage:
          (json['attendancePercentage'] as num?)?.toInt() ?? 0,
      leaveBalance: json['leaveBalance'] is Map<String, dynamic>
          ? LeaveBalanceModel.fromJson(
              json['leaveBalance'] as Map<String, dynamic>)
          : const LeaveBalanceModel(
              casualUsed: 0, casualTotal: 10, sickUsed: 0, sickTotal: 6),
      pendingTasks: (json['pendingTasks'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TaskModel.fromJson)
          .toList(),
      upcomingMeetings: (json['upcomingMeetings'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MeetingModel.fromJson)
          .toList(),
      recentNotices: (json['recentNotices'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(NoticeModel.fromJson)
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
      systemUptime: json['systemUptime']?.toString() ?? '99.2%',
      topOffices: (json['topOffices'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(OfficeModel.fromJson)
          .toList(),
      recentActivities: (json['recentActivities'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ActivityModel.fromJson)
          .toList(),
    );
  }
}

class MediaFileModel {
  final String id;
  final String fileName;
  final String fileType;
  final String contentType;
  final int fileSize;
  final String secureUrl;
  final String publicId;
  final String resourceType;
  final String? folder;
  final String? entityType;
  final String? entityId;
  final String? uploadedBy;
  final DateTime createdAt;

  const MediaFileModel({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.contentType,
    required this.fileSize,
    required this.secureUrl,
    required this.publicId,
    required this.resourceType,
    this.folder,
    this.entityType,
    this.entityId,
    this.uploadedBy,
    required this.createdAt,
  });

  factory MediaFileModel.fromJson(Map<String, dynamic> json) {
    return MediaFileModel(
      id: json['id']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      fileType: json['fileType']?.toString() ?? 'DOCUMENT',
      contentType: json['contentType']?.toString() ?? '',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      secureUrl: json['secureUrl']?.toString() ?? '',
      publicId: json['publicId']?.toString() ?? '',
      resourceType: json['resourceType']?.toString() ?? 'raw',
      folder: json['folder']?.toString(),
      entityType: json['entityType']?.toString(),
      entityId: json['entityId']?.toString(),
      uploadedBy: json['uploadedBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}

class MetricBreakdownItem {
  final String label;
  final double progress;
  final String countLabel;

  const MetricBreakdownItem({
    required this.label,
    required this.progress,
    required this.countLabel,
  });

  factory MetricBreakdownItem.fromJson(Map<String, dynamic> json) {
    return MetricBreakdownItem(
      label: json['label']?.toString() ?? '',
      progress: ((json['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      countLabel: json['countLabel']?.toString() ?? '',
    );
  }
}

class ReportCardItem {
  final String title;
  final String description;
  final String category;

  const ReportCardItem({
    required this.title,
    required this.description,
    required this.category,
  });

  factory ReportCardItem.fromJson(Map<String, dynamic> json) {
    return ReportCardItem(
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
    );
  }
}

class ReportsSummaryModel {
  final String period;
  final bool superAdmin;
  final List<MetricBreakdownItem> breakdown;
  final List<ReportCardItem> availableReports;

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
      breakdown: (json['breakdown'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MetricBreakdownItem.fromJson)
          .toList(),
      availableReports: (json['availableReports'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ReportCardItem.fromJson)
          .toList(),
    );
  }
}

class WorkspaceSettingsModel {
  final String id;
  final String? officeId;
  final String organizationName;
  final String workingDays;
  final String weekendDays;
  final String defaultShiftStart;
  final String defaultShiftEnd;
  final int gracePeriodMinutes;
  final int halfDayThresholdMinutes;
  final int defaultCasualLeaves;
  final int defaultSickLeaves;
  final String timezone;
  final int backupRetentionDays;
  final bool autoDailyBackup;

  const WorkspaceSettingsModel({
    required this.id,
    this.officeId,
    required this.organizationName,
    required this.workingDays,
    required this.weekendDays,
    required this.defaultShiftStart,
    required this.defaultShiftEnd,
    required this.gracePeriodMinutes,
    required this.halfDayThresholdMinutes,
    required this.defaultCasualLeaves,
    required this.defaultSickLeaves,
    required this.timezone,
    required this.backupRetentionDays,
    required this.autoDailyBackup,
  });

  factory WorkspaceSettingsModel.fromJson(Map<String, dynamic> json) {
    return WorkspaceSettingsModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString(),
      organizationName:
          json['organizationName']?.toString() ?? 'OMS Enterprise',
      workingDays:
          json['workingDays']?.toString() ?? 'MON,TUE,WED,THU,FRI',
      weekendDays: json['weekendDays']?.toString() ?? 'SAT,SUN',
      defaultShiftStart: json['defaultShiftStart']?.toString() ?? '09:00',
      defaultShiftEnd: json['defaultShiftEnd']?.toString() ?? '17:30',
      gracePeriodMinutes: (json['gracePeriodMinutes'] as num?)?.toInt() ?? 15,
      halfDayThresholdMinutes:
          (json['halfDayThresholdMinutes'] as num?)?.toInt() ?? 120,
      defaultCasualLeaves:
          (json['defaultCasualLeaves'] as num?)?.toInt() ?? 10,
      defaultSickLeaves: (json['defaultSickLeaves'] as num?)?.toInt() ?? 6,
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      backupRetentionDays:
          (json['backupRetentionDays'] as num?)?.toInt() ?? 30,
      autoDailyBackup: json['autoDailyBackup'] as bool? ?? true,
    );
  }
}

class HolidayModel {
  final String id;
  final String? officeId;
  final String? officeName;
  final String holidayDate;
  final String name;
  final String holidayType;
  final String? description;
  final bool optional;

  const HolidayModel({
    required this.id,
    this.officeId,
    this.officeName,
    required this.holidayDate,
    required this.name,
    required this.holidayType,
    this.description,
    required this.optional,
  });

  factory HolidayModel.fromJson(Map<String, dynamic> json) {
    return HolidayModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString(),
      officeName: json['officeName']?.toString(),
      holidayDate: json['holidayDate']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      holidayType: json['holidayType']?.toString() ?? 'Public',
      description: json['description']?.toString(),
      optional: json['optional'] as bool? ?? false,
    );
  }
}

class ShiftDefinitionModel {
  final String id;
  final String? officeId;
  final String? officeName;
  final String name;
  final String shiftType;
  final String startTime;
  final String endTime;
  final int gracePeriodMinutes;
  final int halfDayThresholdMinutes;
  final bool active;

  const ShiftDefinitionModel({
    required this.id,
    this.officeId,
    this.officeName,
    required this.name,
    required this.shiftType,
    required this.startTime,
    required this.endTime,
    required this.gracePeriodMinutes,
    required this.halfDayThresholdMinutes,
    required this.active,
  });

  factory ShiftDefinitionModel.fromJson(Map<String, dynamic> json) {
    return ShiftDefinitionModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString(),
      officeName: json['officeName']?.toString(),
      name: json['name']?.toString() ?? '',
      shiftType: json['shiftType']?.toString() ?? 'Standard',
      startTime: json['startTime']?.toString() ?? '09:00',
      endTime: json['endTime']?.toString() ?? '17:30',
      gracePeriodMinutes: (json['gracePeriodMinutes'] as num?)?.toInt() ?? 15,
      halfDayThresholdMinutes:
          (json['halfDayThresholdMinutes'] as num?)?.toInt() ?? 120,
      active: json['active'] as bool? ?? true,
    );
  }
}

class ShiftRosterModel {
  final String id;
  final String officeId;
  final String officeName;
  final String employeeId;
  final String employeeName;
  final String department;
  final String shiftId;
  final String shiftName;
  final String shiftTime;
  final String rosterDate;
  final String coverageStatus;
  final String? notes;

  const ShiftRosterModel({
    required this.id,
    required this.officeId,
    required this.officeName,
    required this.employeeId,
    required this.employeeName,
    required this.department,
    required this.shiftId,
    required this.shiftName,
    required this.shiftTime,
    required this.rosterDate,
    required this.coverageStatus,
    this.notes,
  });

  factory ShiftRosterModel.fromJson(Map<String, dynamic> json) {
    return ShiftRosterModel(
      id: json['id']?.toString() ?? '',
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      shiftId: json['shiftId']?.toString() ?? '',
      shiftName: json['shiftName']?.toString() ?? '',
      shiftTime: json['shiftTime']?.toString() ?? '',
      rosterDate: json['rosterDate']?.toString() ?? '',
      coverageStatus: json['coverageStatus']?.toString() ?? 'Scheduled',
      notes: json['notes']?.toString(),
    );
  }
}

class AppNotificationModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final bool read;
  final String? referenceType;
  final String? referenceId;
  final DateTime createdAt;

  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.read,
    this.referenceType,
    this.referenceId,
    required this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'SYSTEM',
      read: json['read'] as bool? ?? false,
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}

class GlobalSearchHitModel {
  final String entityType;
  final String id;
  final String title;
  final String subtitle;
  final String status;

  const GlobalSearchHitModel({
    required this.entityType,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  factory GlobalSearchHitModel.fromJson(Map<String, dynamic> json) {
    return GlobalSearchHitModel(
      entityType: json['entityType']?.toString() ?? '',
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
    );
  }
}

class RolePermissionModel {
  final String id;
  final String roleName;
  final String moduleName;
  final bool canView;
  final bool canCreate;
  final bool canEdit;
  final bool canApprove;
  final bool canDelete;
  final bool branchScoped;
  final bool custom;

  const RolePermissionModel({
    required this.id,
    required this.roleName,
    required this.moduleName,
    required this.canView,
    required this.canCreate,
    required this.canEdit,
    required this.canApprove,
    required this.canDelete,
    required this.branchScoped,
    required this.custom,
  });

  factory RolePermissionModel.fromJson(Map<String, dynamic> json) {
    return RolePermissionModel(
      id: json['id']?.toString() ?? '',
      roleName: json['roleName']?.toString() ?? '',
      moduleName: json['moduleName']?.toString() ?? '',
      canView: json['canView'] as bool? ?? false,
      canCreate: json['canCreate'] as bool? ?? false,
      canEdit: json['canEdit'] as bool? ?? false,
      canApprove: json['canApprove'] as bool? ?? false,
      canDelete: json['canDelete'] as bool? ?? false,
      branchScoped: json['branchScoped'] as bool? ?? true,
      custom: json['custom'] as bool? ?? false,
    );
  }

  RolePermissionModel copyWith({
    bool? canView,
    bool? canCreate,
    bool? canEdit,
    bool? canApprove,
    bool? canDelete,
    bool? branchScoped,
  }) {
    return RolePermissionModel(
      id: id,
      roleName: roleName,
      moduleName: moduleName,
      canView: canView ?? this.canView,
      canCreate: canCreate ?? this.canCreate,
      canEdit: canEdit ?? this.canEdit,
      canApprove: canApprove ?? this.canApprove,
      canDelete: canDelete ?? this.canDelete,
      branchScoped: branchScoped ?? this.branchScoped,
      custom: custom,
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'moduleName': moduleName,
        'canView': canView,
        'canCreate': canCreate,
        'canEdit': canEdit,
        'canApprove': canApprove,
        'canDelete': canDelete,
        'branchScoped': branchScoped,
      };
}

class PunctualityReportModel {
  final String period;
  final int totalPunches;
  final int onTimeCount;
  final int lateCount;
  final int halfDayCount;
  final double punctualityRate;

  const PunctualityReportModel({
    required this.period,
    required this.totalPunches,
    required this.onTimeCount,
    required this.lateCount,
    required this.halfDayCount,
    required this.punctualityRate,
  });

  factory PunctualityReportModel.fromJson(Map<String, dynamic> json) {
    return PunctualityReportModel(
      period: json['period']?.toString() ?? 'This Month',
      totalPunches: (json['totalPunches'] as num?)?.toInt() ?? 0,
      onTimeCount: (json['onTimeCount'] as num?)?.toInt() ?? 0,
      lateCount: (json['lateCount'] as num?)?.toInt() ?? 0,
      halfDayCount: (json['halfDayCount'] as num?)?.toInt() ?? 0,
      punctualityRate: (json['punctualityRate'] as num?)?.toDouble() ?? 100.0,
    );
  }
}

class LeaveUtilizationItemModel {
  final String leaveType;
  final int requestsCount;
  final int approvedDays;
  final int pendingDays;

  const LeaveUtilizationItemModel({
    required this.leaveType,
    required this.requestsCount,
    required this.approvedDays,
    required this.pendingDays,
  });

  factory LeaveUtilizationItemModel.fromJson(Map<String, dynamic> json) {
    return LeaveUtilizationItemModel(
      leaveType: json['leaveType']?.toString() ?? '',
      requestsCount: (json['requestsCount'] as num?)?.toInt() ?? 0,
      approvedDays: (json['approvedDays'] as num?)?.toInt() ?? 0,
      pendingDays: (json['pendingDays'] as num?)?.toInt() ?? 0,
    );
  }
}

class LeaveUtilizationReportModel {
  final String period;
  final int totalRequests;
  final int totalApprovedDays;
  final List<LeaveUtilizationItemModel> byType;

  const LeaveUtilizationReportModel({
    required this.period,
    required this.totalRequests,
    required this.totalApprovedDays,
    required this.byType,
  });

  factory LeaveUtilizationReportModel.fromJson(Map<String, dynamic> json) {
    return LeaveUtilizationReportModel(
      period: json['period']?.toString() ?? 'This Month',
      totalRequests: (json['totalRequests'] as num?)?.toInt() ?? 0,
      totalApprovedDays: (json['totalApprovedDays'] as num?)?.toInt() ?? 0,
      byType: (json['byType'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(LeaveUtilizationItemModel.fromJson)
          .toList(),
    );
  }
}

class SystemBackupModel {
  final String id;
  final String backupName;
  final String backupType;
  final int recordCount;
  final int sizeBytes;
  final String checksum;
  final String status;
  final String? createdBy;
  final int retentionDays;
  final DateTime createdAt;

  const SystemBackupModel({
    required this.id,
    required this.backupName,
    required this.backupType,
    required this.recordCount,
    required this.sizeBytes,
    required this.checksum,
    required this.status,
    this.createdBy,
    required this.retentionDays,
    required this.createdAt,
  });

  factory SystemBackupModel.fromJson(Map<String, dynamic> json) {
    return SystemBackupModel(
      id: json['id']?.toString() ?? '',
      backupName: json['backupName']?.toString() ?? '',
      backupType: json['backupType']?.toString() ?? 'MANUAL',
      recordCount: (json['recordCount'] as num?)?.toInt() ?? 0,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      checksum: json['checksum']?.toString() ?? '',
      status: json['status']?.toString() ?? 'COMPLETED',
      createdBy: json['createdBy']?.toString(),
      retentionDays: (json['retentionDays'] as num?)?.toInt() ?? 30,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
              DateTime.now()
          : DateTime.now(),
    );
  }
}
