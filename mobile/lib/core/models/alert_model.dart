class AlertModel {
  final int id;
  final int farmId;
  final String ruleType;
  final String severity;
  final String title;
  final String? body;
  final String? entityType;
  final int? entityId;
  final String status;
  final DateTime createdAt;

  const AlertModel({
    required this.id,
    required this.farmId,
    required this.ruleType,
    required this.severity,
    required this.title,
    this.body,
    this.entityType,
    this.entityId,
    required this.status,
    required this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) => AlertModel(
        id: json['id'] as int,
        farmId: json['farmId'] as int,
        ruleType: json['ruleType'] as String,
        severity: json['severity'] as String? ?? 'warning',
        title: json['title'] as String,
        body: json['body'] as String?,
        entityType: json['entityType'] as String?,
        entityId: json['entityId'] as int?,
        status: json['status'] as String? ?? 'open',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}
