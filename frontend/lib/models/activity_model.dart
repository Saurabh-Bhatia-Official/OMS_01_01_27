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
    final rawCat = json['category']?.toString().toLowerCase() ?? 'system';
    final category = switch (rawCat) {
      'office' => ActivityCategory.office,
      'user' => ActivityCategory.user,
      'employee' => ActivityCategory.employee,
      'report' => ActivityCategory.report,
      _ => ActivityCategory.system,
    };

    return ActivityModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      actor: json['actor']?.toString() ?? 'System',
      category: category,
      timestamp: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
