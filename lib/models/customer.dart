class Customer {
  final int? id;
  final String name;
  final String phone;
  final String email;
  final String location;
  final String type;
  final String notes;
  final DateTime? createdAt;

  const Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.location = '',
    this.type = 'New',
    this.notes = '',
    this.createdAt,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    String? location,
    String? type,
    String? notes,
    DateTime? createdAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      location: location ?? this.location,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'location': location,
        'type': type,
        'notes': notes,
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory Customer.fromMap(Map<String, Object?> map) => Customer(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        email: map['email'] as String? ?? '',
        location: map['location'] as String? ?? '',
        type: map['type'] as String? ?? 'New',
        notes: map['notes'] as String? ?? '',
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
      );
}
