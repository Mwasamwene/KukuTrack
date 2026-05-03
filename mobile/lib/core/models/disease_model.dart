class DiseaseModel {
  final String id;
  final String flockId;
  final String flockName;
  final String diseaseName;
  final DateTime date;
  final int affectedCount;
  final String? treatment;
  final String? notes;

  const DiseaseModel({
    required this.id,
    required this.flockId,
    required this.flockName,
    required this.diseaseName,
    required this.date,
    required this.affectedCount,
    this.treatment,
    this.notes,
  });

  DiseaseModel copyWith({
    String? id,
    String? flockId,
    String? flockName,
    String? diseaseName,
    DateTime? date,
    int? affectedCount,
    String? treatment,
    String? notes,
  }) =>
      DiseaseModel(
        id: id ?? this.id,
        flockId: flockId ?? this.flockId,
        flockName: flockName ?? this.flockName,
        diseaseName: diseaseName ?? this.diseaseName,
        date: date ?? this.date,
        affectedCount: affectedCount ?? this.affectedCount,
        treatment: treatment ?? this.treatment,
        notes: notes ?? this.notes,
      );

  factory DiseaseModel.fromMap(Map m) => DiseaseModel(
        id: (m['id'] ?? '').toString(),
        flockId: (m['flockId'] ?? '').toString(),
        flockName: (m['flockName'] ?? '').toString(),
        diseaseName: (m['diseaseName'] ?? '').toString(),
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
        affectedCount: int.tryParse(m['affectedCount'].toString()) ?? 0,
        treatment: m['treatment']?.toString(),
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'flockId': flockId,
        'flockName': flockName,
        'diseaseName': diseaseName,
        'date': date.toIso8601String(),
        'affectedCount': affectedCount,
        if (treatment != null) 'treatment': treatment,
        if (notes != null) 'notes': notes,
      };
}
