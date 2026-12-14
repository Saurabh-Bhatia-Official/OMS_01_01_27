/// Activity log entry for Super Admin and Office dashboards.
enum ActivityCategory { office, user, employee, system, report }

class ActivityModel {
  final String id;
  final String title;
  final String subtitle;
  final String actor;
  final ActivityCategory category;
  final DateTime timestamp;

  const ActivityModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.actor,
    required this.category,
    required this.timestamp,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    return ActivityModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      actor: json['actor']?.toString() ?? 'System',
      category: _parseCategory(json['category']?.toString()),
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  static ActivityCategory _parseCategory(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'office':
        return ActivityCategory.office;
      case 'user':
        return ActivityCategory.user;
      case 'employee':
        return ActivityCategory.employee;
      case 'report':
        return ActivityCategory.report;
      case 'system':
      default:
        return ActivityCategory.system;
    }
  }
}
