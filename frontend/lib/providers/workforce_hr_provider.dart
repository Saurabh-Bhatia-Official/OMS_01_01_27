import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';

/// State & API provider for Modules 2-8:
/// Remote Work, Advanced Leave Policies, Projects & Sprints, Timesheets,
/// Onboarding & Offboarding, Performance & OKRs, Training & Compliance.
class WorkforceHrProvider extends ChangeNotifier {
  final ApiClient _api;

  WorkforceHrProvider(this._api);

  bool _isLoading = false;
  String? _lastError;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // Module 2: Hybrid & Remote Work
  List<Map<String, dynamic>> workModePolicies = [];
  List<Map<String, dynamic>> remoteWorkRequests = [];

  // Module 3: Advanced Leave Policies & Accruals
  List<Map<String, dynamic>> leavePolicies = [];
  List<Map<String, dynamic>> myAccruals = [];

  // Module 4: Projects & Sprints
  List<Map<String, dynamic>> projects = [];
  List<Map<String, dynamic>> sprints = [];
  List<Map<String, dynamic>> projectTasks = [];

  // Module 5: Timesheets
  List<Map<String, dynamic>> timesheets = [];
  Map<String, dynamic>? timesheetSummary;

  // Module 6: Onboarding & Offboarding
  List<Map<String, dynamic>> onboardingWorkflows = [];
  List<Map<String, dynamic>> checklistTasks = [];
  List<Map<String, dynamic>> offboardings = [];

  // Module 7: Performance & OKRs
  List<Map<String, dynamic>> performanceReviews = [];
  List<Map<String, dynamic>> objectives = [];

  // Module 8: Training & Compliance
  List<Map<String, dynamic>> trainingCourses = [];
  List<Map<String, dynamic>> trainingEnrollments = [];
  Map<String, dynamic>? complianceSummary;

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

  // --- Module 2: Hybrid & Remote Work ---
  Future<void> loadRemoteWork({String? officeId, bool all = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/remote-work/policies', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/remote-work/requests', queryParams: {
            'all': all,
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        workModePolicies = _asList(res[0]);
        remoteWorkRequests = _asList(res[1]);
      });

  Future<bool> createWorkModePolicy(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/remote-work/policies', body: body);
      });

  Future<bool> submitRemoteRequest(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/remote-work/requests', body: body);
      });

  Future<bool> reviewRemoteRequest(String id, String status, String remarks) =>
      _guard(() async {
        await _api.patch('/api/remote-work/requests/$id/status', body: {
          'status': status,
          'remarks': remarks,
        });
      });

  // --- Module 3: Advanced Leave Policies & Accruals ---
  Future<void> loadLeavePolicies({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/leave-policies', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/leave-policies/my-accruals'),
        ]);
        leavePolicies = _asList(res[0]);
        myAccruals = _asList(res[1]);
      });

  Future<bool> createLeavePolicy(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/leave-policies', body: body);
      });

  Future<bool> runLeaveAccrual(String policyId, String periodLabel, double carryForward) =>
      _guard(() async {
        await _api.post('/api/leave-policies/$policyId/run-accrual', body: {
          'periodLabel': periodLabel,
          'carryForwardDays': carryForward,
        });
      });

  // --- Module 4: Projects & Sprints ---
  Future<void> loadProjects({String? officeId}) => _loadWrap(() async {
        final res = await _api.get('/api/projects', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        });
        projects = _asList(res);
      });

  Future<void> loadProjectWorkspace(String projectId) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/projects/$projectId/sprints'),
          _api.get('/api/projects/$projectId/tasks'),
        ]);
        sprints = _asList(res[0]);
        projectTasks = _asList(res[1]);
      });

  Future<bool> createProject(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/projects', body: body);
      });

  Future<bool> updateProjectStatus(String id, String status) => _guard(() async {
        await _api.patch('/api/projects/$id/status', body: {'status': status});
      });

  Future<bool> createSprint(String projectId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/projects/$projectId/sprints', body: body);
      });

  Future<bool> createProjectTask(String projectId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/projects/$projectId/tasks', body: body);
      });

  Future<bool> updateProjectTaskStatus(String taskId, String status) =>
      _guard(() async {
        await _api.patch('/api/project-tasks/$taskId/status',
            body: {'status': status});
      });

  // --- Module 5: Timesheets ---
  Future<void> loadTimesheets({String? officeId, bool all = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/timesheets', queryParams: {
            'all': all,
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/timesheets/summary', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        timesheets = _asList(res[0]);
        timesheetSummary = _asMap(res[1]);
      });

  Future<bool> logTimesheet(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/timesheets', body: body);
      });

  Future<bool> reviewTimesheet(String id, String status) => _guard(() async {
        await _api.patch('/api/timesheets/$id/status', body: {'status': status});
      });

  // --- Module 6: Onboarding & Offboarding ---
  Future<void> loadOnboardingOffboarding({String? officeId, bool isAdmin = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/onboarding/workflows', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          if (isAdmin)
            _api.get('/api/offboarding', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
        ]);
        onboardingWorkflows = _asList(res[0]);
        if (isAdmin && res.length > 1) {
          offboardings = _asList(res[1]);
        }
      });

  Future<void> loadChecklistTasks(String workflowId) => _loadWrap(() async {
        checklistTasks =
            _asList(await _api.get('/api/onboarding/workflows/$workflowId/tasks'));
      });

  Future<bool> createOnboardingWorkflow(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/onboarding/workflows', body: body);
      });

  Future<bool> addChecklistTask(String wfId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/onboarding/workflows/$wfId/tasks', body: body);
      });

  Future<bool> toggleChecklistTask(String taskId, bool completed) =>
      _guard(() async {
        await _api.patch('/api/onboarding/tasks/$taskId',
            body: {'completed': completed});
      });

  Future<bool> createOffboarding(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/offboarding', body: body);
      });

  Future<bool> updateOffboardingClearance(String id, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.patch('/api/offboarding/$id/clearance', body: body);
      });

  // --- Module 7: Performance & OKRs ---
  Future<void> loadPerformanceOkrs({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/performance/reviews', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/okrs', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        performanceReviews = _asList(res[0]);
        objectives = _asList(res[1]);
      });

  Future<bool> createPerformanceReview(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/performance/reviews', body: body);
      });

  Future<bool> createObjective(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/okrs', body: body);
      });

  Future<bool> addKeyResult(String objectiveId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/okrs/$objectiveId/key-results', body: body);
      });

  Future<bool> updateKeyResult(String krId, double currentValue) =>
      _guard(() async {
        await _api.patch('/api/okrs/key-results/$krId',
            body: {'currentValue': currentValue});
      });

  // --- Module 8: Training & Compliance ---
  Future<void> loadTraining({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/training/courses', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/training/enrollments'),
          _api.get('/api/training/compliance-summary'),
        ]);
        trainingCourses = _asList(res[0]);
        trainingEnrollments = _asList(res[1]);
        complianceSummary = _asMap(res[2]);
      });

  Future<bool> createTrainingCourse(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/training/courses', body: body);
      });

  Future<bool> enrollEmployee(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/training/enrollments', body: body);
      });

  Future<bool> updateEnrollment(String id, int progressPercent, int? score) =>
      _guard(() async {
        await _api.patch('/api/training/enrollments/$id', body: {
          'progressPercent': progressPercent,
          if (score != null) 'assessmentScore': score,
        });
      });
}
