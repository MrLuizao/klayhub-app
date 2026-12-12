import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore: `/courts/{courtId}` — canchas del club (padel).
/// `type`: 'indoor' | 'outdoor'; `slot_minutes` null = usa el del club.
class Court {
  const Court({
    required this.id,
    required this.branchId,
    required this.name,
    required this.type,
    required this.surface,
    required this.capacity,
    required this.pricePerHour,
    this.slotMinutes,
    this.active = true,
    this.description = '',
    this.photoUrl = '',
    this.blocks = const [],
  });

  final String id;
  final String branchId;
  final String name;

  /// 'indoor' | 'outdoor'
  final String type;
  final String surface;
  final int capacity;
  final double pricePerHour;

  /// Duración del slot en minutos — null = la del club (`config/club`).
  final int? slotMinutes;
  final bool active;
  final String description;
  final String photoUrl;

  /// Bloqueos manuales: `{date: 'YYYY-MM-DD', from: 'HH:MM', to: 'HH:MM',
  /// reason}` — mantenimiento, torneo, etc.
  final List<CourtBlock> blocks;

  factory Court.fromMap(String id, Map<String, dynamic> map) => Court(
    id: id,
    branchId: map['branch_id'] as String? ?? 'default',
    name: map['name'] as String? ?? '',
    type: map['type'] as String? ?? 'indoor',
    surface: map['surface'] as String? ?? '',
    capacity: (map['capacity'] as num?)?.toInt() ?? 4,
    pricePerHour: (map['price_per_hour'] as num?)?.toDouble() ?? 0,
    slotMinutes: (map['slot_minutes'] as num?)?.toInt(),
    active: map['active'] as bool? ?? true,
    description: map['description'] as String? ?? '',
    photoUrl: map['photo_url'] as String? ?? '',
    blocks: (map['blocks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CourtBlock.fromMap)
        .toList(),
  );
}

class CourtBlock {
  const CourtBlock({
    required this.date,
    required this.from,
    required this.to,
    this.reason = '',
  });

  final String date;
  final String from;
  final String to;
  final String reason;

  factory CourtBlock.fromMap(Map<String, dynamic> map) => CourtBlock(
    date: map['date'] as String? ?? '',
    from: map['from'] as String? ?? '',
    to: map['to'] as String? ?? '',
    reason: map['reason'] as String? ?? '',
  );
}

/// `GET /api/courts/:id/slots?date=` → un slot por inicio de la rejilla.
class CourtSlot {
  const CourtSlot({
    required this.time,
    required this.endTime,
    required this.minutes,
    required this.price,
    required this.deposit,
    required this.available,
    this.reason,
  });

  /// 'HH:MM' inicio.
  final String time;
  final String endTime;
  final int minutes;
  final double price;
  final double deposit;
  final bool available;

  /// 'booked' | 'blocked' | 'past' — solo cuando !available.
  final String? reason;

  factory CourtSlot.fromMap(Map<String, dynamic> map) => CourtSlot(
    time: map['time'] as String? ?? '',
    endTime: map['endTime'] as String? ?? '',
    minutes: (map['minutes'] as num?)?.toInt() ?? 60,
    price: (map['price'] as num?)?.toDouble() ?? 0,
    deposit: (map['deposit'] as num?)?.toDouble() ?? 0,
    available: map['available'] as bool? ?? false,
    reason: map['reason'] as String?,
  );
}

class CourtSlotsResponse {
  const CourtSlotsResponse({
    required this.courtId,
    required this.date,
    required this.slotMinutes,
    required this.slots,
  });

  final String courtId;
  final String date;
  final int slotMinutes;
  final List<CourtSlot> slots;

  factory CourtSlotsResponse.fromMap(Map<String, dynamic> map) =>
      CourtSlotsResponse(
        courtId: map['courtId'] as String? ?? '',
        date: map['date'] as String? ?? '',
        slotMinutes: (map['slotMinutes'] as num?)?.toInt() ?? 60,
        slots: (map['slots'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CourtSlot.fromMap)
            .toList(),
      );
}

/// `GET /api/club` o doc Firestore `/config/club` — horarios del club,
/// duración del slot, ventana de reserva, anticipo y cancelación.
class ClubConfig {
  const ClubConfig({
    this.slotMinutes = 60,
    this.cancellationHours = 6,
    this.bookingWindowDays = 8,
    this.depositPercent = 50,
    this.holdMinutes = 10,
    this.openHours = const {},
  });

  final int slotMinutes;
  final int cancellationHours;
  final int bookingWindowDays;
  final int depositPercent;
  final int holdMinutes;

  /// 'sun'..'sat' → {open: 'HH:MM', close: 'HH:MM'} — null = cerrado.
  final Map<String, ClubOpenHours?> openHours;

  static const dayKeys = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

  /// Llave de día para una fecha `YYYY-MM-DD` (misma que el server).
  static String dayKeyOf(String date) {
    final d = DateTime.tryParse('${date}T12:00:00Z');
    if (d == null) return 'mon';
    return dayKeys[d.weekday % 7];
  }

  /// Horario del día — null si el club está cerrado ese día.
  ClubOpenHours? hoursFor(String date) => openHours[dayKeyOf(date)];

  factory ClubConfig.fromApi(Map<String, dynamic> map) {
    final rawHours = (map['openHours'] as Map<String, dynamic>?) ?? const {};
    final hours = <String, ClubOpenHours?>{};
    for (final key in dayKeys) {
      final v = rawHours[key];
      hours[key] = v is Map<String, dynamic>
          ? ClubOpenHours(
              open: v['open'] as String? ?? '07:00',
              close: v['close'] as String? ?? '23:00',
            )
          : null;
    }
    return ClubConfig(
      slotMinutes: (map['slotMinutes'] as num?)?.toInt() ?? 60,
      cancellationHours: (map['cancellationHours'] as num?)?.toInt() ?? 6,
      bookingWindowDays: (map['bookingWindowDays'] as num?)?.toInt() ?? 8,
      depositPercent: (map['depositPercent'] as num?)?.toInt() ?? 50,
      holdMinutes: (map['holdMinutes'] as num?)?.toInt() ?? 10,
      openHours: hours,
    );
  }

  /// Doc Firestore `/config/club` — snake_case como lo guarda el B2B.
  factory ClubConfig.fromFirestore(Map<String, dynamic> map) {
    final rawHours = (map['open_hours'] as Map<String, dynamic>?) ?? const {};
    final hours = <String, ClubOpenHours?>{};
    for (final key in dayKeys) {
      final v = rawHours[key];
      hours[key] = v is Map<String, dynamic>
          ? ClubOpenHours(
              open: v['open'] as String? ?? '07:00',
              close: v['close'] as String? ?? '23:00',
            )
          : null;
    }
    int num_(String key, int fallback, int min, int max) {
      final n = (map[key] as num?)?.toInt();
      if (n == null || n < min || n > max) return fallback;
      return n;
    }

    return ClubConfig(
      slotMinutes: num_('slot_minutes', 60, 15, 240),
      cancellationHours: num_('cancellation_hours', 6, 0, 168),
      bookingWindowDays: num_('booking_window_days', 8, 1, 60),
      depositPercent: num_('deposit_percent', 50, 0, 100),
      holdMinutes: num_('hold_minutes', 10, 1, 60),
      openHours: hours,
    );
  }
}

class ClubOpenHours {
  const ClubOpenHours({required this.open, required this.close});

  /// 'HH:MM'
  final String open;
  final String close;
}

/// Reserva de cancha del socio — doc `bookings/{id}` con campos de slot.
/// `status`: 'pending_payment' | 'confirmed' | 'cancelled' | 'expired'.
class CourtBooking {
  const CourtBooking({
    required this.id,
    required this.courtId,
    required this.courtName,
    this.branchId = '',
    required this.slotDate,
    required this.slotTime,
    required this.durationMinutes,
    required this.status,
    this.price = 0,
    this.deposit = 0,
    this.balance = 0,
    this.createdAt,
  });

  final String id;
  final String courtId;
  final String courtName;

  /// Sede donde está la cancha (`branch_id` del booking).
  final String branchId;

  /// 'YYYY-MM-DD'
  final String slotDate;

  /// 'HH:MM'
  final String slotTime;
  final int durationMinutes;
  final String status;
  final double price;
  final double deposit;
  final double balance;
  final DateTime? createdAt;

  bool get isConfirmed => status == 'confirmed';
  bool get isPendingPayment => status == 'pending_payment';

  /// Llave única de la reserva — `courtId|date|time`.
  String get key => '$courtId|$slotDate|$slotTime';

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Hora civil de CDMX (UTC-6, igual que el backend de reservas).
  static DateTime cdmxNow() =>
      DateTime.now().toUtc().subtract(const Duration(hours: 6));

  factory CourtBooking.fromMap(String id, Map<String, dynamic> map) {
    final created = map['created_at'];
    return CourtBooking(
      id: id,
      courtId: map['court_id'] as String? ?? '',
      courtName: map['court_name'] as String? ?? '',
      branchId: map['branch_id'] as String? ?? '',
      slotDate: map['slot_date'] as String? ?? '',
      slotTime: map['slot_time'] as String? ?? '',
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 60,
      status: map['status'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      deposit: (map['deposit'] as num?)?.toDouble() ?? 0,
      balance: (map['balance'] as num?)?.toDouble() ?? 0,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
