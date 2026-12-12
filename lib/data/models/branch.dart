/// Firestore: `/branches/{branchId}`
class Branch {
  const Branch({
    required this.id,
    required this.brandId,
    required this.name,
    required this.maxCapacity,
    required this.currentCapacity,
    this.status = 'OPEN',
    this.imageUrl,
    this.address,
    this.schedule,
    this.openMinutes = 0,
    this.closeMinutes = 0,
    this.lat,
    this.lng,
  });

  final String id;
  final String brandId;
  final String name;
  final int maxCapacity;
  final int currentCapacity;
  final String status;
  final String? imageUrl;
  final String? address;
  final String? schedule;

  /// Minutos desde medianoche — horario de la sede (B2B `open_minutes`/
  /// `close_minutes`). 0 = no configurado.
  final int openMinutes;
  final int closeMinutes;
  final double? lat;
  final double? lng;

  bool get isOpen => status == 'OPEN';
  bool get hasLocation => lat != null && lng != null;
  double get occupancy =>
      maxCapacity <= 0 ? 0 : (currentCapacity / maxCapacity).clamp(0.0, 1.0);

  /// "07:00 – 23:00" desde open/close minutes; cae a `schedule` legacy.
  String get hoursLabel {
    if (openMinutes > 0 && closeMinutes > openMinutes) {
      String fmt(int m) =>
          '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
      return '${fmt(openMinutes)} – ${fmt(closeMinutes)}';
    }
    return schedule ?? '';
  }

  factory Branch.fromMap(String id, Map<String, dynamic> map) => Branch(
    id: id,
    brandId: map['brand_id'] as String? ?? '',
    name: map['name'] as String? ?? '',
    maxCapacity: (map['max_capacity'] as num?)?.toInt() ?? 0,
    currentCapacity: (map['current_capacity'] as num?)?.toInt() ?? 0,
    status: map['status'] as String? ?? 'OPEN',
    imageUrl: map['image_url'] as String?,
    address: map['address'] as String?,
    schedule: map['schedule'] as String?,
    openMinutes: (map['open_minutes'] as num?)?.toInt() ?? 0,
    closeMinutes: (map['close_minutes'] as num?)?.toInt() ?? 0,
    lat: (map['lat'] as num?)?.toDouble(),
    lng: (map['lng'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'brand_id': brandId,
    'name': name,
    'max_capacity': maxCapacity,
    'current_capacity': currentCapacity,
    'status': status,
    'image_url': imageUrl,
    'address': address,
    'schedule': schedule,
    'open_minutes': openMinutes,
    'close_minutes': closeMinutes,
    'lat': lat,
    'lng': lng,
  };

  Branch copyWith({int? currentCapacity}) => Branch(
    id: id,
    brandId: brandId,
    name: name,
    maxCapacity: maxCapacity,
    currentCapacity: currentCapacity ?? this.currentCapacity,
    status: status,
    imageUrl: imageUrl,
    address: address,
    schedule: schedule,
    openMinutes: openMinutes,
    closeMinutes: closeMinutes,
    lat: lat,
    lng: lng,
  );
}
