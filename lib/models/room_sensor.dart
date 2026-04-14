/// Model data untuk sensor ruangan.
///
/// Merepresentasikan satu sensor (suhu, kelembapan, dll.) beserta
/// nilainya, satuan, status ON/OFF, dan waktu pembaruan terakhir.
class RoomSensor {
  final String id;
  final String name;
  final double value;
  final String unit;
  final bool status; // true = ON, false = OFF
  final DateTime updatedAt;

  const RoomSensor({
    required this.id,
    required this.name,
    required this.value,
    required this.unit,
    required this.status,
    required this.updatedAt,
  });

  /// Membuat [RoomSensor] dari Map JSON (biasanya dari response API).
  factory RoomSensor.fromJson(Map<String, dynamic> json) {
    return RoomSensor(
      id: json['id'] as String,
      name: json['name'] as String,
      value: (json['value'] as num).toDouble(),
      unit: json['unit'] as String,
      status: json['status'] == 'on' || json['status'] == true,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Mengubah [RoomSensor] menjadi Map JSON untuk disimpan ke cache.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'value': value,
      'unit': unit,
      'status': status ? 'on' : 'off',
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Menyalin objek dengan nilai yang diperbarui (immutable helper).
  RoomSensor copyWith({
    String? id,
    String? name,
    double? value,
    String? unit,
    bool? status,
    DateTime? updatedAt,
  }) {
    return RoomSensor(
      id: id ?? this.id,
      name: name ?? this.name,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
