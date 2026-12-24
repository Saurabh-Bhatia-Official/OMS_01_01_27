import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';

/// State & API provider for Modules 9-16:
/// Payroll & Statutory Rules, Expenses, Office Assets, Helpdesk,
/// Visitors, Desk & Room Booking, Stationery & Pantry, Facility & Vendors.
class FinanceOpsProvider extends ChangeNotifier {
  final ApiClient _api;

  FinanceOpsProvider(this._api);

  bool _isLoading = false;
  String? _lastError;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // Module 9: Payroll & Statutory Rules
  List<Map<String, dynamic>> statutoryRules = [];
  List<Map<String, dynamic>> salaryStructures = [];
  List<Map<String, dynamic>> payrollRuns = [];
  List<Map<String, dynamic>> payslips = [];

  // Module 10: Expenses
  List<Map<String, dynamic>> expenses = [];
  Map<String, dynamic>? expenseSummary;

  // Module 11: Assets
  List<Map<String, dynamic>> assets = [];

  // Module 12: Helpdesk
  List<Map<String, dynamic>> tickets = [];
  List<Map<String, dynamic>> ticketComments = [];

  // Module 13: Visitors
  List<Map<String, dynamic>> visitors = [];

  // Module 14: Desks & Bookings
  List<Map<String, dynamic>> desks = [];
  List<Map<String, dynamic>> deskBookings = [];

  // Module 15: Supplies
  List<Map<String, dynamic>> supplies = [];

  // Module 16: Facilities & Vendors
  List<Map<String, dynamic>> vendors = [];
  List<Map<String, dynamic>> maintenanceRequests = [];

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

  // --- Module 9: Payroll ---
  Future<void> loadPayroll({String? officeId, bool isAdmin = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          if (isAdmin)
            _api.get('/api/payroll/statutory-rules', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
          if (isAdmin)
            _api.get('/api/payroll/structures', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
          if (isAdmin)
            _api.get('/api/payroll/runs', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
          _api.get('/api/payroll/payslips'),
        ]);
        if (isAdmin && res.length >= 4) {
          statutoryRules = _asList(res[0]);
          salaryStructures = _asList(res[1]);
          payrollRuns = _asList(res[2]);
          payslips = _asList(res[3]);
        } else {
          payslips = _asList(res.last);
        }
      });

  Future<bool> upsertStatutoryRule(Map<String, dynamic> body) => _guard(() async {
        await _api.put('/api/payroll/statutory-rules', body: body);
      });

  Future<bool> deleteStatutoryRule(String id) => _guard(() async {
        await _api.delete('/api/payroll/statutory-rules/$id');
      });

  Future<bool> upsertSalaryStructure(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.put('/api/payroll/structures', body: body);
      });

  Future<bool> runPayroll(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/payroll/runs', body: body);
      });

  Future<bool> finalizePayrollRun(String runId) => _guard(() async {
        await _api.post('/api/payroll/runs/$runId/finalize');
      });

  // --- Module 10: Expenses ---
  Future<void> loadExpenses({String? officeId, bool all = true}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/expenses', queryParams: {
            'all': all,
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          if (all)
            _api.get('/api/expenses/summary', queryParams: {
              if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            }),
        ]);
        expenses = _asList(res[0]);
        if (all && res.length > 1) {
          expenseSummary = _asMap(res[1]);
        }
      });

  Future<bool> submitExpense(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/expenses', body: body);
      });

  Future<bool> reviewExpense(String id, String status, String remarks,
          {String? paymentReference}) =>
      _guard(() async {
        await _api.patch('/api/expenses/$id/status', body: {
          'status': status,
          'remarks': remarks,
          if (paymentReference != null && paymentReference.isNotEmpty)
            'paymentReference': paymentReference,
        });
      });

  // --- Module 11: Assets ---
  Future<void> loadAssets({String? officeId, String? status}) =>
      _loadWrap(() async {
        assets = _asList(await _api.get('/api/assets', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          if (status != null && status.isNotEmpty) 'status': status,
        }));
      });

  Future<bool> createAsset(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/assets', body: body);
      });

  Future<bool> assignAsset(String assetId, String employeeId, String notes) =>
      _guard(() async {
        await _api.post('/api/assets/$assetId/assign',
            body: {'employeeId': employeeId, 'notes': notes});
      });

  Future<bool> returnAsset(String assetId, String notes) => _guard(() async {
        await _api.post('/api/assets/$assetId/return', body: {'notes': notes});
      });

  Future<bool> scheduleAssetMaintenance(String assetId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/assets/$assetId/maintenance', body: body);
      });

  // --- Module 12: Helpdesk ---
  Future<void> loadHelpdesk({String? officeId, String? status}) =>
      _loadWrap(() async {
        tickets = _asList(await _api.get('/api/helpdesk/tickets', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          if (status != null && status.isNotEmpty) 'status': status,
        }));
      });

  Future<void> loadTicketComments(String ticketId) => _loadWrap(() async {
        ticketComments =
            _asList(await _api.get('/api/helpdesk/tickets/$ticketId/comments'));
      });

  Future<bool> createTicket(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/helpdesk/tickets', body: body);
      });

  Future<bool> updateTicket(String ticketId, Map<String, dynamic> body) =>
      _guard(() async {
        await _api.patch('/api/helpdesk/tickets/$ticketId', body: body);
      });

  Future<bool> addTicketComment(String ticketId, String bodyText, bool internal) =>
      _guard(() async {
        await _api.post('/api/helpdesk/tickets/$ticketId/comments',
            body: {'body': bodyText, 'internal': internal});
      });

  // --- Module 13: Visitors ---
  Future<void> loadVisitors({String? officeId}) => _loadWrap(() async {
        visitors = _asList(await _api.get('/api/visitors', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        }));
      });

  Future<bool> checkInVisitor(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/visitors/check-in', body: body);
      });

  Future<bool> checkOutVisitor(String id) => _guard(() async {
        await _api.post('/api/visitors/$id/check-out');
      });

  // --- Module 14: Desks & Room Booking ---
  Future<void> loadDesks({String? officeId, String? date}) =>
      _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/desks', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/desks/bookings', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
            if (date != null && date.isNotEmpty) 'date': date,
          }),
        ]);
        desks = _asList(res[0]);
        deskBookings = _asList(res[1]);
      });

  Future<bool> createDesk(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/desks', body: body);
      });

  Future<bool> bookDesk(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/desks/bookings', body: body);
      });

  Future<bool> cancelDeskBooking(String bookingId) => _guard(() async {
        await _api.patch('/api/desks/bookings/$bookingId/cancel');
      });

  // --- Module 15: Stationery & Pantry Supplies ---
  Future<void> loadSupplies({String? officeId, bool lowStockOnly = false}) =>
      _loadWrap(() async {
        supplies = _asList(await _api.get('/api/supplies', queryParams: {
          if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          'lowStockOnly': lowStockOnly,
        }));
      });

  Future<bool> createSupplyItem(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/supplies', body: body);
      });

  Future<bool> requestSupply(String itemId, int quantity, String reason) =>
      _guard(() async {
        await _api.post('/api/supplies/requests',
            body: {'itemId': itemId, 'quantity': quantity, 'reason': reason});
      });

  Future<bool> restockSupply(String itemId, int quantity, String notes) =>
      _guard(() async {
        await _api.post('/api/supplies/$itemId/restock',
            body: {'quantity': quantity, 'notes': notes});
      });

  // --- Module 16: Facilities & Vendors ---
  Future<void> loadFacilities({String? officeId}) => _loadWrap(() async {
        final res = await Future.wait([
          _api.get('/api/facilities/vendors', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
          _api.get('/api/facilities/maintenance', queryParams: {
            if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
          }),
        ]);
        vendors = _asList(res[0]);
        maintenanceRequests = _asList(res[1]);
      });

  Future<bool> createVendor(Map<String, dynamic> body) => _guard(() async {
        await _api.post('/api/facilities/vendors', body: body);
      });

  Future<bool> createMaintenanceRequest(Map<String, dynamic> body) =>
      _guard(() async {
        await _api.post('/api/facilities/maintenance', body: body);
      });

  Future<bool> updateMaintenanceStatus(String id, String status, double? actualCost) =>
      _guard(() async {
        await _api.patch('/api/facilities/maintenance/$id/status', body: {
          'status': status,
          if (actualCost != null) 'actualCost': actualCost,
        });
      });
}
