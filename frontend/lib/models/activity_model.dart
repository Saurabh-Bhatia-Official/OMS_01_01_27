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
}
