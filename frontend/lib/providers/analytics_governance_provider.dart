import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';

/// State & API provider for Modules 18-22, 24-26, 28, 31, 32, 34:
/// Approvals, Surveys, ATS, Org Chart, Travel & Fleet, Workforce Analytics,
/// Executive KPIs, Bulk Imports, Audit Trail, Offline Sync, Capacity Forecasting,
/// Multi-Company & Group Governance.
class AnalyticsGovernanceProvider extends ChangeNotifier {
  final ApiClient _api;

  AnalyticsGovernanceProvider(this._api);

  bool _isLoading = false;
  String? _lastError;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // Module 18: Multi-Level Approvals
  List<Map<String, dynamic>> approvalWorkflows = [];
  List<Map<String, dynamic>> approvalInstances = [];

  // Module 19: Pulse Surveys
  List<Map<String, dynamic>> surveys = [];
  Map<String, dynamic>? surveyResults;

  // Module 20: Recruitment (ATS)
  List<Map<String, dynamic>> jobPostings = [];
  List<Map<String, dynamic>> candidates = [];
  List<Map<String, dynamic>> applications = [];
  List<Map<String, dynamic>> atsPipeline = [];

  // Module 21: Org Chart
  Map<String, dynamic>? orgChart;

  // Module 22: Travel & Fleet
  List<Map<String, dynamic>> travelRequests = [];
  List<Map<String, dynamic>> fleetVehicles = [];

  // Module 24: Workforce Analytics
  Map<String, dynamic>? workforceAnalytics;

  // Module 25: Executive KPIs
  List<Map<String, dynamic>> kpiDefinitions = [];
  Map<String, dynamic>? kpiDashboard;

  // Module 26: Bulk Imports
  List<Map<String, dynamic>> importJobs = [];
  Map<String, dynamic>? lastImportResult;

  // Module 28: Audit Trail
  List<Map<String, dynamic>> auditLogs = [];
  Map<String, dynamic>? complianceSummary;

  // Module 31: Offline Check-In Sync
  List<Map<String, dynamic>> offlineSyncHistory = [];

  // Module 32: Capacity Forecasting
  List<Map<String, dynamic>> forecasts = [];
  Map<String, dynamic>? forecastSummary;

  // Module 34: Multi-Company & Group Governance
  List<Map<String, dynamic>> companyGroups = [];
  List<Map<String, dynamic>> companies = [];
  Map<String, dynamic>? consolidatedReport;

  List<Map<String, dynamic>> _asList(dynamic raw) {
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

  Map<String, dynamic>? _asMap(dynamic raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : null;

  Future<bool> _guard(Future<void> Function() fn) async {
    _lastError = null;
    try {
      await fn();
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

  Future<void> _loadWrap(Future<void> Function() fn) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      await fn();
    } on ApiException catch (e) {
      _lastError = e.message;
    } catch (e) {
      _lastError = '$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Module 18: Multi-Level Approvals ---
  Future<void> loadApprovals() => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/approvals/workflows'),
          _api.get('/api/approvals/instances'),
        ]);
        approvalWorkflows = _asList(res[0]);
        approvalInstances = _asList(res[1]);
      });

  Future<bool> createApprovalWorkflow(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/approvals/workflows', body: body);
      });

  Future<bool> startApprovalInstance(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/approvals/instances', body: body);
      });

  Future<bool> actOnApproval(String instanceId, String decision, String remarks) =>
      _guard(() async {
        await _api.post('/api/approvals/instances/$instanceId/action',
            body: {'decision': decision, 'remarks': remarks});
      });

  // --- Module 19: Pulse Surveys ---
  Future<void> loadSurveys() => _loadWrap(() async {
        surveys = _asList(await _api.get('/api/surveys'));
      });

  Future<void> loadSurveyResults(String surveyId) => _loadWrap(() async {
        surveyResults = _asMap(await _api.get('/api/surveys/$surveyId/results'));
      });

  Future<bool> createSurvey(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/surveys', body: body);
      });

  Future<bool> submitSurveyResponse(String surveyId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/surveys/$surveyId/responses', body: body);
      });

  // --- Module 20: Recruitment (ATS) ---
  Future<void> loadAts({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/ats/jobs', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/ats/candidates'),
          _api.get('/api/ats/applications'),
          _api.get('/api/ats/pipeline'),
        ]);
        jobPostings = _asList(res[0]);
        candidates = _asList(res[1]);
        applications = _asList(res[2]);
        atsPipeline = _asList(res[3]);
      });

  Future<bool> createJobPosting(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/ats/jobs', body: body);
      });

  Future<bool> createCandidate(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/ats/candidates', body: body);
      });

  Future<bool> applyToJob(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/ats/applications', body: body);
      });

  Future<bool> updateApplicationStage(String id, String stage, String? notes) =>
      _guard(() async {
        await _api.patch('/api/ats/applications/$id/stage',
            body: {'stage': stage, if (notes != null) 'notes': notes});
      });

  Future<bool> convertCandidateToOnboarding(String applicationId) =>
      _guard(() async {
        await _api.post('/api/ats/applications/$applicationId/convert-to-onboarding');
      });

  // --- Module 21: Org Chart ---
  Future<void> loadOrgChart({String? officeId}) => _loadWrap(() async {
        orgChart = _asMap(await _api.get('/api/org-chart', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }));
      });

  // --- Module 22: Travel & Fleet ---
  Future<void> loadTravelFleet({String? officeId, bool isAdmin = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/travel/requests', queryParams: {
            'all': isAdmin,
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          if (isAdmin)
            _api.get('/api/fleet/vehicles', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
        ]);
        travelRequests = _asList(res[0]);
        if (isAdmin && res.length > 1) {
          fleetVehicles = _asList(res[1]);
        }
      });

  Future<bool> submitTravelRequest(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/travel/requests', body: body);
      });

  Future<bool> reviewTravelRequest(String id, String status, String remarks) =>
      _guard(() async {
        await _api.patch('/api/travel/requests/$id/status',
            body: {'status': status, 'remarks': remarks});
      });

  Future<bool> registerVehicle(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/fleet/vehicles', body: body);
      });

  // --- Module 24: Workforce Analytics ---
  Future<void> loadWorkforceAnalytics({String? officeId, int days = 30}) =>
      _loadWrap(() async {
        workforceAnalytics =
            _asMap(await _api.get('/api/analytics/workforce', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          'days': days,
        }));
      });

  // --- Module 25: Executive KPIs ---
  Future<void> loadKpis({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/kpis'),
          _api.get('/api/kpis/dashboard', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        kpiDefinitions = _asList(res[0]);
        kpiDashboard = _asMap(res[1]);
      });

  Future<bool> createKpi(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/kpis', body: body);
      });

  Future<bool> deleteKpi(String id) => _guard(() async {
        await _api.delete('/api/kpis/$id');
      });

  // --- Module 26: Bulk Imports ---
  Future<void> loadImports() => _loadWrap(() async {
        importJobs = _asList(await _api.get('/api/imports/jobs'));
      });

  Future<bool> uploadEmployeesCsv(
      List<int> bytes, String filename, String officeId) =>
      _guard(() async {
        lastImportResult = _asMap(await _api.multipart(
          'POST',
          '/api/imports/employees',
          fieldName: 'file',
          bytes: bytes,
          filename: filename,
          queryParams: {'officeId': officeId},
        ));
      });

  // --- Module 28: Audit Trail & Compliance ---
  Future<void> loadAuditCompliance({String? moduleName, String? severity}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/audit/logs', queryParams: {
            if (moduleName != null && moduleName.isNotEmpty)
              'module': moduleName,
            if (severity != null && severity.isNotEmpty) 'severity': severity,
            'page': 0,
            'size': 50,
          }),
          _api.get('/api/audit/compliance-summary'),
        ]);
        auditLogs = _asList(res[0]);
        complianceSummary = _asMap(res[1]);
      });

  // --- Module 31: Offline Check-In Sync ---
  Future<void> loadOfflineSyncHistory() => _loadWrap(() async {
        offlineSyncHistory =
            _asList(await _api.get('/api/office-ops/attendance/sync/history'));
      });

  Future<bool> syncOfflinePunches(List<Map<String, dynamic>> punches) =>
      _guard(() async {
        await _api.post('/api/office-ops/attendance/sync', body: {
          'punches': punches,
        });
      });

  // --- Module 32: Capacity Forecasting ---
  Future<void> loadForecasting({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/forecasting', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/forecasting/summary', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        forecasts = _asList(res[0]);
        forecastSummary = _asMap(res[1]);
      });

  Future<bool> createForecast(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/forecasting', body: body);
      });

  // --- Module 34: Multi-Company & Group Governance ---
  Future<void> loadGovernance() => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/governance/groups'),
          _api.get('/api/governance/companies'),
          _api.get('/api/governance/consolidated-report'),
        ]);
        companyGroups = _asList(res[0]);
        companies = _asList(res[1]);
        consolidatedReport = _asMap(res[2]);
      });

  Future<bool> createCompanyGroup(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/governance/groups', body: body);
      });

  Future<bool> createCompany(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/governance/companies', body: body);
      });
}
