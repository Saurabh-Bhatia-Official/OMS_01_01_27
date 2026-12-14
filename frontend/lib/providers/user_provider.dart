import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/models/user_model.dart';

/// Manages Super Admin user directory, filtering, and CRUD against Spring Boot APIs.
class UserProvider extends ChangeNotifier {
  final OmsApiService api;

  UserProvider(this.api);

  List<UserModel> _users = [];
  String _searchQuery = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';
  bool _isLoading = false;
  String? _errorMessage;

  List<UserModel> get users => List.unmodifiable(_users);
  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalUsersCount => _users.length;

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

  Future<void> fetchUsers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _users = await api.listUsers(size: 100);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserModel?> addUser(UserModel user, {String? password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await api.createUser(user, password: password);
      _users = [created, ..._users];
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserModel?> updateUser(UserModel updated, {String? password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final saved = await api.updateUser(updated, password: password);
      _users = _users.map((u) => u.id == saved.id ? saved : u).toList();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteUser(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await api.deleteUser(id);
      _users = _users.where((u) => u.id != id).toList();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserModel?> uploadUserAvatar(
      String id, Uint8List bytes, String filename) async {
    try {
      final saved = await api.uploadUserAvatar(id, bytes, filename);
      _users = _users.map((u) => u.id == saved.id ? saved : u).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<UserModel?> deleteUserAvatar(String id) async {
    try {
      final saved = await api.deleteUserAvatar(id);
      _users = _users.map((u) => u.id == saved.id ? saved : u).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }
}
