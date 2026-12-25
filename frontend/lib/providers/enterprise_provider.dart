import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';

/// Centralized state & API integration provider for the 7 Enterprise OMS modules:
/// 1. Geo-Fenced & Biometric Attendance
/// 2. Document Versioning & E-Signatures
/// 3. Automated Multi-Channel Alerts
/// 4. REST API & Calendar Integrations
/// 5. Enterprise Security & SSO Controls
/// 6. System Backup, Recovery & Uptime SLA
/// 7. Subscription, Licensing & Seat Billing
class EnterpriseProvider extends ChangeNotifier {
  final ApiClient _api;

  EnterpriseProvider(this._api);

  bool _isLoading = false;
  String? _lastError;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // Module 1: Geo-Fenced & Biometric Attendance
  List<Map<String, dynamic>> geofences = [];
  List<Map<String, dynamic>> biometricDevices = [];
  List<Map<String, dynamic>> biometricLogs = [];
  Map<String, dynamic>? geoAttendanceReport;
  Map<String, dynamic>? lastGeoVerify;

  // Module 2: Document Versioning & E-Signatures
  List<Map<String, dynamic>> documents = [];
  Map<String, dynamic>? selectedDocDetails;
  List<Map<String, dynamic>> signatureRequests = [];

  // Module 3: Automated Multi-Channel Alerts
  List<Map<String, dynamic>> alertRules = [];
  List<Map<String, dynamic>> alertTemplates = [];
  List<Map<String, dynamic>> alertLogs = [];
  List<Map<String, dynamic>> alertProviders = [];

  // Module 4: REST API & Calendar Integrations
  List<Map<String, dynamic>> apiKeys = [];
  Map<String, dynamic>? apiUsageSummary;
  List<Map<String, dynamic>> calendarIntegrations = [];
  List<Map<String, dynamic>> calendarProviders = [];
  List<Map<String, dynamic>> calendarEvents = [];
  Map<String, dynamic>? calendarSummary;
  String? lastCreatedRawApiKey;

  // Module 5: Enterprise Security & SSO Controls
  Map<String, dynamic>? securityPolicy;
  Map<String, dynamic>? securityOverview;
  List<Map<String, dynamic>> ssoProviders = [];
  List<Map<String, dynamic>> userSessions = [];
  List<Map<String, dynamic>> loginAttempts = [];
  List<Map<String, dynamic>> auditLogs = [];

  // Module 6: System Backup, Recovery & Uptime SLA
  List<Map<String, dynamic>> backups = [];
  Map<String, dynamic>? slaReport;
  Map<String, dynamic>? slaConfig;
  List<Map<String, dynamic>> downtimeEvents = [];
  Map<String, dynamic>? lastBackupVerify;

  // Module 7: Subscription, Licensing & Seat Billing
  List<Map<String, dynamic>> plans = [];
  List<Map<String, dynamic>> subscriptions = [];
  List<Map<String, dynamic>> invoices = [];
  List<Map<String, dynamic>> payments = [];
  Map<String, dynamic>? seatUsage;
  Map<String, dynamic>? paymentConfig;
  Map<String, dynamic>? lastFeatureCheck;
  Map<String, dynamic>? lastCreatedOrder;
  Map<String, dynamic>? lastPaymentVerification;

  List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map && raw['items'] is List) {
      return (raw['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Future<bool> _guard(Future<void> Function() action) async {
    _lastError = null;
    try {
      await action();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return false;
    }
  }

  // ==================== MODULE 1: GEO-FENCE & BIOMETRIC ====================
  Future<void> loadGeoBiometricModule({String? officeId, bool isAdmin = true}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/geofence', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
        if (isAdmin)
          _api.get('/api/biometric/devices', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        if (isAdmin)
          _api.get('/api/biometric/logs', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            'page': 0,
            'size': 30,
          }),
        if (isAdmin)
          _api.get('/api/geofence/attendance-report', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            'days': 30,
          }),
      ]);
      geofences = _asMapList(res[0]);
      if (isAdmin && res.length >= 4) {
        biometricDevices = _asMapList(res[1]);
        biometricLogs = _asMapList(res[2]);
        geoAttendanceReport = _asMap(res[3]);
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createGeofence({
    required String officeId,
    required String name,
    required double latitude,
    required double longitude,
    required int radiusMeters,
    required bool enforced,
  }) =>
      _guard(() async {
        await _api.post('/api/geofence', body: {
          'officeId': officeId,
          'name': name,
          'latitude': latitude,
          'longitude': longitude,
          'radiusMeters': radiusMeters,
          'enforced': enforced,
        });
        geofences = _asMapList(await _api.get('/api/geofence', queryParams: {'officeId': officeId}));
      });

  Future<bool> deleteGeofence(String id, {String? officeId}) => _guard(() async {
        await _api.delete('/api/geofence/$id');
        geofences = _asMapList(await _api.get('/api/geofence', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }));
      });

  Future<bool> verifyLocation(String officeId, double lat, double lng) => _guard(() async {
        lastGeoVerify = _asMap(await _api.post('/api/geofence/verify', body: {
          'officeId': officeId,
          'latitude': lat,
          'longitude': lng,
        }));
      });

  Future<bool> geoCheckIn(String officeId, double lat, double lng) => _guard(() async {
        await _api.post('/api/geofence/check-in', body: {
          'officeId': officeId,
          'latitude': lat,
          'longitude': lng,
        });
      });

  Future<bool> geoCheckOut(String officeId, double lat, double lng) => _guard(() async {
        await _api.post('/api/geofence/check-out', body: {
          'officeId': officeId,
          'latitude': lat,
          'longitude': lng,
        });
      });

  Future<bool> registerBiometricDevice({
    required String officeId,
    required String deviceName,
    required String serialNumber,
    required String vendor,
    String? endpointUrl,
  }) =>
      _guard(() async {
        await _api.post('/api/biometric/devices', body: {
          'officeId': officeId,
          'deviceName': deviceName,
          'serialNumber': serialNumber,
          'vendor': vendor,
          if (endpointUrl != null && endpointUrl.isNotEmpty) 'endpointUrl': endpointUrl,
        });
        biometricDevices = _asMapList(await _api.get('/api/biometric/devices'));
      });

  Future<Map<String, dynamic>?> syncBiometricDevice(String deviceId) async {
    _lastError = null;
    try {
      final res = _asMap(await _api.post('/api/biometric/devices/$deviceId/sync'));
      biometricDevices = _asMapList(await _api.get('/api/biometric/devices'));
      notifyListeners();
      return res;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  // ==================== MODULE 2: DOC VERSIONING & E-SIGN ====================
  Future<void> loadDocumentsAndSignatures() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/media', queryParams: {'page': 0, 'size': 50}),
        _api.get('/api/signatures'),
      ]);
      documents = _asMapList(res[0]);
      signatureRequests = _asMapList(res[1]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadDocumentDetails(String mediaFileId) => _guard(() async {
        selectedDocDetails = _asMap(await _api.get('/api/documents/$mediaFileId/details'));
      });

  Future<bool> uploadNewDocument(List<int> bytes, String filename) => _guard(() async {
        await _api.multipart(
          'POST',
          '/api/media/upload/document',
          fieldName: 'file',
          bytes: bytes,
          filename: filename,
          queryParams: {'folder': 'oms/enterprise/docs', 'entityType': 'DOCUMENT'},
        );
        documents = _asMapList(await _api.get('/api/media', queryParams: {'page': 0, 'size': 50}));
      });

  Future<bool> uploadNewVersion(String mediaFileId, List<int> bytes, String filename, String changeSummary) =>
      _guard(() async {
        await _api.multipart(
          'POST',
          '/api/documents/$mediaFileId/versions/upload',
          fieldName: 'file',
          bytes: bytes,
          filename: filename,
          queryParams: {'changeSummary': changeSummary},
        );
        selectedDocDetails = _asMap(await _api.get('/api/documents/$mediaFileId/details'));
        documents = _asMapList(await _api.get('/api/media', queryParams: {'page': 0, 'size': 50}));
      });

  Future<bool> requestSignature({
    required String mediaFileId,
    String? officeId,
    required String signerName,
    required String signerEmail,
    required String provider,
    String? message,
  }) =>
      _guard(() async {
        await _api.post('/api/signatures', body: {
          'mediaFileId': mediaFileId,
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          'signerName': signerName,
          'signerEmail': signerEmail,
          'provider': provider,
          if (message != null && message.isNotEmpty) 'message': message,
        });
        signatureRequests = _asMapList(await _api.get('/api/signatures'));
        selectedDocDetails = _asMap(await _api.get('/api/documents/$mediaFileId/details'));
      });

  Future<bool> updateSignatureStatus(String id, String status) => _guard(() async {
        await _api.patch('/api/signatures/$id/status', body: {'status': status});
        signatureRequests = _asMapList(await _api.get('/api/signatures'));
      });

  // ==================== MODULE 3: MULTI-CHANNEL ALERTS ====================
  Future<void> loadAlertsModule() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/alerts/rules'),
        _api.get('/api/alerts/templates'),
        _api.get('/api/alerts/logs'),
        _api.get('/api/alerts/providers'),
      ]);
      alertRules = _asMapList(res[0]);
      alertTemplates = _asMapList(res[1]);
      alertLogs = _asMapList(res[2]);
      alertProviders = _asMapList(res[3]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createAlertRule({
    String? officeId,
    required String name,
    required String eventType,
    required String channel,
    String? recipientRole,
    String? recipientAddress,
    String? scheduleCron,
  }) =>
      _guard(() async {
        await _api.post('/api/alerts/rules', body: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          'name': name,
          'eventType': eventType,
          'channel': channel,
          if (recipientRole != null && recipientRole.isNotEmpty) 'recipientRole': recipientRole,
          if (recipientAddress != null && recipientAddress.isNotEmpty) 'recipientAddress': recipientAddress,
          if (scheduleCron != null && scheduleCron.isNotEmpty) 'scheduleCron': scheduleCron,
        });
        alertRules = _asMapList(await _api.get('/api/alerts/rules'));
      });

  Future<bool> toggleAlertRule(String id, bool enabled) => _guard(() async {
        await _api.patch('/api/alerts/rules/$id', body: {'enabled': enabled});
        alertRules = _asMapList(await _api.get('/api/alerts/rules'));
      });

  Future<bool> deleteAlertRule(String id) => _guard(() async {
        await _api.delete('/api/alerts/rules/$id');
        alertRules = _asMapList(await _api.get('/api/alerts/rules'));
      });

  Future<bool> triggerAlertRule(String id, String subject, String body) => _guard(() async {
        await _api.post('/api/alerts/rules/$id/trigger', body: {'subject': subject, 'body': body});
        alertLogs = _asMapList(await _api.get('/api/alerts/logs'));
      });

  Future<bool> createAlertTemplate({
    required String name,
    required String eventType,
    required String channel,
    required String subjectTemplate,
    required String bodyTemplate,
  }) =>
      _guard(() async {
        await _api.post('/api/alerts/templates', body: {
          'name': name,
          'eventType': eventType,
          'channel': channel,
          'subjectTemplate': subjectTemplate,
          'bodyTemplate': bodyTemplate,
        });
        alertTemplates = _asMapList(await _api.get('/api/alerts/templates'));
      });

  Future<bool> deleteAlertTemplate(String id) => _guard(() async {
        await _api.delete('/api/alerts/templates/$id');
        alertTemplates = _asMapList(await _api.get('/api/alerts/templates'));
      });

  Future<bool> retryAlertLog(String logId) => _guard(() async {
        await _api.post('/api/alerts/logs/$logId/retry');
        alertLogs = _asMapList(await _api.get('/api/alerts/logs'));
      });

  // ==================== MODULE 4: API KEYS & CALENDAR ====================
  Future<void> loadApiCalendarModule({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/integrations/api-keys'),
        _api.get('/api/integrations/api-keys/usage'),
        _api.get('/api/calendar/export/summary', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
        _api.get('/api/calendar/events', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }),
      ]);
      apiKeys = _asMapList(res[0]);
      apiUsageSummary = _asMap(res[1]);
      calendarSummary = _asMap(res[2]);
      calendarEvents = _asMapList(res[3]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadCalendarEvents({String? officeId, String? startDate, String? endDate}) => _guard(() async {
        calendarEvents = _asMapList(await _api.get('/api/calendar/events', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
          if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
        }));
      });

  Future<List<int>?> exportCalendarIcsBytes({
    String? officeId,
    String? startDate,
    String? endDate,
    bool upcomingOnly = false,
  }) async {
    _lastError = null;
    try {
      final bytes = await _api.getBytes('/api/calendar/export/ics', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
        if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
        if (upcomingOnly) 'upcomingOnly': true,
      });
      calendarSummary = _asMap(await _api.get('/api/calendar/export/summary', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      }));
      notifyListeners();
      return bytes;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }

  Future<List<int>?> exportSelectedCalendarIcsBytes(List<String> eventIds, {String? officeId}) async {
    _lastError = null;
    try {
      final bytes = await _api.postBytes('/api/calendar/export/ics/selected', body: {
        'eventIds': eventIds,
      });
      calendarSummary = _asMap(await _api.get('/api/calendar/export/summary', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      }));
      notifyListeners();
      return bytes;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> createApiKey(String name, String scopes, int rateLimitPerMin) => _guard(() async {
        final data = _asMap(await _api.post('/api/integrations/api-keys', body: {
          'name': name,
          'scopes': scopes,
          'rateLimitPerMin': rateLimitPerMin,
        }));
        lastCreatedRawApiKey = data?['apiKey']?.toString();
        apiKeys = _asMapList(await _api.get('/api/integrations/api-keys'));
      });

  Future<bool> revokeApiKey(String id) => _guard(() async {
        await _api.delete('/api/integrations/api-keys/$id');
        apiKeys = _asMapList(await _api.get('/api/integrations/api-keys'));
      });

  Future<bool> saveCalendarIntegration({
    String? officeId,
    required String provider,
    String? calendarId,
    required String syncDirection,
  }) =>
      _guard(() async {
        await _api.post('/api/integrations/calendars', body: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          'provider': provider,
          if (calendarId != null && calendarId.isNotEmpty) 'calendarId': calendarId,
          'syncDirection': syncDirection,
          'enabled': false,
        });
        calendarIntegrations = _asMapList(await _api.get('/api/integrations/calendars'));
      });

  Future<bool> syncCalendar(String id) => _guard(() async {
        await _api.post('/api/integrations/calendars/$id/sync');
        calendarIntegrations = _asMapList(await _api.get('/api/integrations/calendars'));
      });

  Future<bool> deleteCalendar(String id) => _guard(() async {
        await _api.delete('/api/integrations/calendars/$id');
        calendarIntegrations = _asMapList(await _api.get('/api/integrations/calendars'));
      });

  Future<String?> fetchIcsExport({String? officeId}) async {
    try {
      return await _api.getText('/api/integrations/calendars/export.ics', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      });
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  // ==================== MODULE 5: ENTERPRISE SECURITY & SSO ====================
  Future<void> loadSecurityModule() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/security/overview'),
        _api.get('/api/security/policy'),
        _api.get('/api/security/sso'),
        _api.get('/api/security/sessions'),
        _api.get('/api/security/login-attempts'),
        _api.get('/api/audit/logs', queryParams: {'page': 0, 'size': 30}),
      ]);
      securityOverview = _asMap(res[0]);
      securityPolicy = _asMap(res[1]);
      ssoProviders = _asMapList(res[2]);
      userSessions = _asMapList(res[3]);
      loginAttempts = _asMapList(res[4]);
      auditLogs = _asMapList(res[5]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveSecurityPolicy(Map<String, dynamic> body) => _guard(() async {
        securityPolicy = _asMap(await _api.put('/api/security/policy', body: body));
        securityOverview = _asMap(await _api.get('/api/security/overview'));
      });

  Future<bool> createSsoProvider(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/security/sso', body: body);
        ssoProviders = _asMapList(await _api.get('/api/security/sso'));
      });

  Future<bool> deleteSsoProvider(String id) => _guard(() async {
        await _api.delete('/api/security/sso/$id');
        ssoProviders = _asMapList(await _api.get('/api/security/sso'));
      });

  Future<bool> revokeSession(String sessionId) => _guard(() async {
        await _api.delete('/api/security/sessions/$sessionId');
        userSessions = _asMapList(await _api.get('/api/security/sessions'));
      });

  // ==================== MODULE 6: BACKUP, RECOVERY & SLA ====================
  Future<void> loadBackupSlaModule() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/backups'),
        _api.get('/api/backups/health-report', queryParams: {'days': 30}),
        _api.get('/api/backups/sla-config'),
        _api.get('/api/backups/uptime/downtime'),
      ]);
      backups = _asMapList(res[0]);
      slaReport = _asMap(res[1]);
      slaConfig = _asMap(res[2]);
      downtimeEvents = _asMapList(res[3]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createBackupSnapshot() => _guard(() async {
        await _api.post('/api/backups');
        backups = _asMapList(await _api.get('/api/backups'));
      });

  Future<bool> verifyBackup(String id) => _guard(() async {
        lastBackupVerify = _asMap(await _api.get('/api/backups/$id/verify'));
      });

  Future<bool> restoreBackupConfirmed(String id) => _guard(() async {
        await _api.post('/api/backups/$id/restore', queryParams: {'confirmRestore': true});
      });

  Future<bool> purgeOldBackups(int days) => _guard(() async {
        await _api.delete('/api/backups/purge', queryParams: {'retentionDays': days});
        backups = _asMapList(await _api.get('/api/backups'));
      });

  Future<bool> runUptimeCheck() => _guard(() async {
        await _api.post('/api/backups/uptime/check', queryParams: {'component': 'DATABASE'});
        slaReport = _asMap(await _api.get('/api/backups/health-report', queryParams: {'days': 30}));
        downtimeEvents = _asMapList(await _api.get('/api/backups/uptime/downtime'));
      });

  Future<bool> saveSlaConfig(Map<String, dynamic> body) => _guard(() async {
        slaConfig = _asMap(await _api.put('/api/backups/sla-config', body: body));
      });

  // ==================== MODULE 7: SUBSCRIPTION & BILLING ====================
  Future<void> loadBillingModule({String? subscriptionStatus, String? invoiceStatus}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _api.get('/api/billing/plans', queryParams: {'includeInactive': true}),
        _api.get('/api/billing/subscriptions', queryParams: {
          if (subscriptionStatus != null && subscriptionStatus.isNotEmpty && subscriptionStatus != 'ALL')
            'status': subscriptionStatus,
        }),
        _api.get('/api/billing/invoices', queryParams: {
          if (invoiceStatus != null && invoiceStatus.isNotEmpty && invoiceStatus != 'ALL')
            'status': invoiceStatus,
        }),
        _api.get('/api/billing/seat-usage'),
        _api.get('/api/billing/payments'),
        _api.get('/api/billing/payments/config'),
      ]);
      plans = _asMapList(res[0]);
      subscriptions = _asMapList(res[1]);
      invoices = _asMapList(res[2]);
      seatUsage = _asMap(res[3]);
      payments = _asMapList(res[4]);
      paymentConfig = _asMap(res[5]);
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createPlan(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/billing/plans', body: body);
        plans = _asMapList(await _api.get('/api/billing/plans', queryParams: {'includeInactive': true}));
      });

  Future<bool> updatePlan(String planId, Map<String, dynamic> body) => _guard(() async {
        await _api.put('/api/billing/plans/$planId', body: body);
        plans = _asMapList(await _api.get('/api/billing/plans', queryParams: {'includeInactive': true}));
      });

  Future<bool> setPlanActive(String planId, bool active) => _guard(() async {
        await _api.patch('/api/billing/plans/$planId/status', body: {'active': active});
        plans = _asMapList(await _api.get('/api/billing/plans', queryParams: {'includeInactive': true}));
      });

  Future<bool> deletePlan(String planId) => _guard(() async {
        await _api.delete('/api/billing/plans/$planId');
        plans = _asMapList(await _api.get('/api/billing/plans', queryParams: {'includeInactive': true}));
      });

  Future<bool> uploadPlanImage(String planId, List<int> bytes, String filename) => _guard(() async {
        await _api.multipart(
          'POST',
          '/api/billing/plans/$planId/image',
          fieldName: 'file',
          bytes: bytes,
          filename: filename,
        );
        plans = _asMapList(await _api.get('/api/billing/plans', queryParams: {'includeInactive': true}));
      });

  Future<Map<String, dynamic>?> createSubscription(Map<String, dynamic> body) async {
    _lastError = null;
    try {
      final created = _asMap(await _api.post('/api/billing/subscriptions', body: body));
      await loadBillingModule();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> changePlan(String subId, String planId, String cycle) => _guard(() async {
        await _api.post('/api/billing/subscriptions/$subId/change-plan', body: {
          'planId': planId,
          'billingCycle': cycle,
        });
        await loadBillingModule();
      });

  Future<bool> renewSubscription(String subId) => _guard(() async {
        await _api.post('/api/billing/subscriptions/$subId/renew');
        await loadBillingModule();
      });

  Future<bool> cancelSubscription(String subId, String reason) => _guard(() async {
        await _api.post('/api/billing/subscriptions/$subId/cancel', body: {'reason': reason});
        await loadBillingModule();
      });

  Future<bool> updateSubscriptionStatus(String subId, String status) => _guard(() async {
        await _api.patch('/api/billing/subscriptions/$subId/status', body: {'status': status});
        await loadBillingModule();
      });

  Future<Map<String, dynamic>?> createPaymentOrder({
    String? subscriptionId,
    String? invoiceId,
    String? idempotencyKey,
  }) async {
    _lastError = null;
    try {
      lastCreatedOrder = _asMap(await _api.post('/api/billing/payments/orders', body: {
        if (subscriptionId != null && subscriptionId.isNotEmpty) 'subscriptionId': subscriptionId,
        if (invoiceId != null && invoiceId.isNotEmpty) 'invoiceId': invoiceId,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty) 'idempotencyKey': idempotencyKey,
      }));
      payments = _asMapList(await _api.get('/api/billing/payments'));
      notifyListeners();
      return lastCreatedOrder;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    String? paymentMethod,
  }) =>
      _guard(() async {
        lastPaymentVerification = _asMap(await _api.post('/api/billing/payments/verify', body: {
          'orderId': orderId,
          'paymentId': paymentId,
          'signature': signature,
          if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
        }));
        await loadBillingModule();
      });

  Future<bool> recordPaymentFailure({
    required String orderId,
    String? paymentId,
    String? failureCode,
    String? failureReason,
    bool cancelled = false,
  }) =>
      _guard(() async {
        await _api.post('/api/billing/payments/fail', body: {
          'orderId': orderId,
          if (paymentId != null && paymentId.isNotEmpty) 'paymentId': paymentId,
          if (failureCode != null && failureCode.isNotEmpty) 'failureCode': failureCode,
          if (failureReason != null && failureReason.isNotEmpty) 'failureReason': failureReason,
          'cancelled': cancelled,
        });
        await loadBillingModule();
      });

  Future<List<int>?> fetchInvoicePdfBytes(String invoiceId) async {
    _lastError = null;
    try {
      return await _api.getBytes('/api/billing/invoices/$invoiceId/pdf');
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> markInvoicePaid(String invoiceId, String ref) => _guard(() async {
        await _api.post('/api/billing/invoices/$invoiceId/mark-paid', body: {
          'paymentReference': ref,
          'paymentMethodLabel': 'Manual Gateway Reference',
        });
        invoices = _asMapList(await _api.get('/api/billing/invoices'));
      });

  Future<bool> checkFeatureAccess(String moduleCode) => _guard(() async {
        lastFeatureCheck = _asMap(await _api.get('/api/billing/feature-access', queryParams: {'module': moduleCode}));
      });
}
