class ModuleRecordModel {
  final String id;
  final String moduleKey;
  final String moduleName;
  final String title;
  final String description;
  final String status;
  final String priority;
  final String? officeId;
  final String? assignee;
  final String? owner;
  final String? dueDate;
  final String? metadata;
  final String? createdBy;

  const ModuleRecordModel({
    required this.id,
    required this.moduleKey,
    required this.moduleName,
    required this.title,
    this.description = '',
    this.status = 'Open',
    this.priority = 'Medium',
    this.officeId,
    this.assignee,
    this.owner,
    this.dueDate,
    this.metadata,
    this.createdBy,
  });

  factory ModuleRecordModel.fromJson(Map<String, dynamic> json) {
    return ModuleRecordModel(
      id: json['id']?.toString() ?? '',
      moduleKey: json['moduleKey']?.toString() ?? '',
      moduleName: json['moduleName']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Open',
      priority: json['priority']?.toString() ?? 'Medium',
      officeId: json['officeId']?.toString(),
      assignee: json['assignee']?.toString(),
      owner: json['owner']?.toString(),
      dueDate: json['dueDate']?.toString(),
      metadata: json['metadata']?.toString(),
      createdBy: json['createdBy']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'moduleKey': moduleKey,
        'moduleName': moduleName,
        'title': title,
        'description': description,
        'status': status,
        'priority': priority,
        'officeId': officeId,
        'assignee': assignee,
        'owner': owner,
        'dueDate': dueDate,
        'metadata': metadata,
      };
}
