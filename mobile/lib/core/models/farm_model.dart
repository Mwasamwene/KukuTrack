class FarmModel {
  final String id;
  final String name;
  final String location;
  final String phone;
  final String ownerId;

  const FarmModel({
    required this.id,
    required this.name,
    required this.location,
    required this.phone,
    required this.ownerId,
  });

  FarmModel copyWith({String? id, String? name, String? location, String? phone, String? ownerId}) =>
      FarmModel(
        id: id ?? this.id,
        name: name ?? this.name,
        location: location ?? this.location,
        phone: phone ?? this.phone,
        ownerId: ownerId ?? this.ownerId,
      );

  factory FarmModel.fromMap(Map m) => FarmModel(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        location: (m['location'] ?? '').toString(),
        phone: (m['phone'] ?? '').toString(),
        ownerId: (m['ownerId'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'location': location,
        'phone': phone,
        'ownerId': ownerId,
      };

  factory FarmModel.fromJson(Map<String, dynamic> json) => FarmModel(
        id: json['_id'] ?? json['id'] ?? '',
        name: json['name'] ?? '',
        location: json['location'] ?? '',
        phone: json['phone'] ?? '',
        ownerId: json['owner'] is Map ? json['owner']['_id'] ?? '' : json['owner'] ?? '',
      );
}
