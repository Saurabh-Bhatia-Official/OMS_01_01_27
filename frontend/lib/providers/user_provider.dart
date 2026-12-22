import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/user_model.dart';

/// Manages Super Admin user directory, filtering, and CRUD via backend APIs.
class UserProvider extends ChangeNotifier {
  final ApiClient _api;

  UserProvider(this._api);

  List<UserModel> _users = [];
  String _searchQuery = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';
  int _totalElements = 0;
  bool _isLoading = false;
  String? _lastError;

  List<UserModel> get users => List.unmodifiable(_users);
  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  int get totalUsersCount =>
      _totalElements > _users.length ? _totalElements : _users.length;

  List<UserModel> get filteredUsers {
    final q = _searchQuery.trim().toLowerCase();
    return _users.where((user) {
      final matchesSearch = q.isEmpty ||
          user.fullName.toLowerCase().contains(q) ||
          user.username.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q) ||
          user.officeName.toLowerCase().contains(q);
      final matchesRole = _roleFilter == 'All' || user.role == _roleFilter;
      final matchesStatus =
          _statusFilter == 'All' || user.status == _statusFilter;
      return matchesSearch && matchesRole && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setRoleFilter(String role) {
    _roleFilter = role;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _roleFilter = 'All';
    _statusFilter = 'All';
    notifyListeners();
  }

  Future<void> loadUsers() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final data =
          await _api.get('/api/users', queryParams: {'page': 0, 'size': 100});
      if (data is Map<String, dynamic>) {
        _users = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(UserModel.fromJson)
            .toList();
        _totalElements =
            (data['totalElements'] as num?)?.toInt() ?? _users.length;
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserModel?> addUser(UserModel user, {String? password}) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/users',
          body: user.toRequestJson(password: password)) as Map<String, dynamic>;
      final created = UserModel.fromJson(data);
      _users = [created, ..._users];
      _totalElements++;
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<UserModel?> updateUser(UserModel updated, {String? password}) async {
    _lastError = null;
    try {
      final data = await _api.put('/api/users/${updated.id}',
              body: updated.toRequestJson(password: password))
          as Map<String, dynamic>;
      final saved = UserModel.fromJson(data);
      _users = _users.map((u) => u.id == saved.id ? saved : u).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteUser(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/users/$id');
      _users = _users.where((u) => u.id != id).toList();
      if (_totalElements > 0) _totalElements--;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<UserModel?> uploadUserAvatar(
      String id, List<int> bytes, String filename) async {
    _lastError = null;
    try {
      final data = await _api.multipart(
        'POST',
        '/api/users/$id/avatar',
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
      ) as Map<String, dynamic>;
      final saved = UserModel.fromJson(data);
      _users = _users.map((u) => u.id == saved.id ? saved : u).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }
}
