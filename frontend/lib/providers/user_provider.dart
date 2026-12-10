import 'package:flutter/foundation.dart';
import 'package:oms_frontend/data/mock_data.dart';
import 'package:oms_frontend/models/user_model.dart';

/// Manages Super Admin user directory, filtering, and dynamic user counts.
class UserProvider extends ChangeNotifier {
  List<UserModel> _users = MockData.initialUsers();
  String _searchQuery = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';

  // Offset so initial Total Users matches reference image (235 + 10 = 245)
  static const int _baseAdditionalUsers = 235;

  List<UserModel> get users => List.unmodifiable(_users);
  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;
  String get statusFilter => _statusFilter;

  /// Dynamically updates from 245 when users are added or deleted.
  int get totalUsersCount => _baseAdditionalUsers + _users.length;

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

  void addUser(UserModel user) {
    _users = [user, ..._users];
    notifyListeners();
  }

  void updateUser(UserModel updated) {
    _users = _users.map((u) => u.id == updated.id ? updated : u).toList();
    notifyListeners();
  }

  void deleteUser(String id) {
    _users = _users.where((u) => u.id != id).toList();
    notifyListeners();
  }

  void resetMockData() {
    _users = MockData.initialUsers();
    clearFilters();
    notifyListeners();
  }
}
