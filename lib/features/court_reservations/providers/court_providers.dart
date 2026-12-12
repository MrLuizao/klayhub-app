import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../../core/config/app_config.dart';
import '../../../core/firebase/api_client.dart';
import '../../../core/firebase/auth_provider.dart';
import '../../../data/models/court.dart';

/// Canchas activas del club — stream Firestore `courts` (read público
/// para autenticados; la disponibilidad real la resuelve el API por slot).
final courtsProvider = StreamProvider<List<Court>>((ref) {
  if (!AppConfig.firebaseActive) return Stream.value(mockCourts);
  return FirebaseFirestore.instance
      .collection('courts')
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((doc) => Court.fromMap(doc.id, doc.data()))
            .where((c) => c.active)
            .toList(),
      );
});

/// Config del club (`/config/club`) — horarios, slot, anticipo,
/// cancelación. Defaults del server si el doc no existe aún.
final clubConfigProvider = StreamProvider<ClubConfig>((ref) {
  if (!AppConfig.firebaseActive) return Stream.value(const ClubConfig());
  return FirebaseFirestore.instance
      .collection('config')
      .doc('club')
      .snapshots()
      .map(
        (doc) => doc.exists
            ? ClubConfig.fromFirestore(doc.data() ?? const {})
            : const ClubConfig(),
      );
});

/// Slots de una cancha en una fecha — `GET /api/courts/:id/slots?date=`.
final courtSlotsProvider = FutureProvider.autoDispose
    .family<CourtSlotsResponse, ({String courtId, String date})>((
      ref,
      args,
    ) async {
      if (!AppConfig.firebaseActive) {
        return CourtSlotsResponse(
          courtId: args.courtId,
          date: args.date,
          slotMinutes: 60,
          slots: mockSlotsFor(args.courtId, args.date),
        );
      }
      final res = await ApiClient.get(
        '/api/courts/${args.courtId}/slots?date=${args.date}',
      );
      return CourtSlotsResponse.fromMap(res);
    });

/// Reservas vigentes del socio — `bookings` donde `auth_uid == uid`
/// y `slot_date >= hoy` (confirmed + pending_payment: el pendiente
/// aún muestra su retención y permite reintentar el pago).
final myCourtBookingsProvider = StreamProvider<List<CourtBooking>>((ref) {
  if (!AppConfig.firebaseActive) {
    return Stream.value(const <CourtBooking>[]);
  }
  final uid = ref.watch(authUidProvider);
  if (uid == null) return Stream.value(const <CourtBooking>[]);
  final today = CourtBooking.dateKey(CourtBooking.cdmxNow());
  return FirebaseFirestore.instance
      .collection('bookings')
      .where('auth_uid', isEqualTo: uid)
      .where('slot_date', isGreaterThanOrEqualTo: today)
      .snapshots()
      .map(
        (snap) =>
            snap.docs
                .map((doc) => CourtBooking.fromMap(doc.id, doc.data()))
                .where(
                  (b) =>
                      b.isConfirmed ||
                      b.isPendingPayment ||
                      b.status == 'cancelled' ||
                      b.status == 'expired',
                )
                // Solo las que aún pueden importar: futuras o de hoy.
                .where(
                  (b) =>
                      '${b.slotDate} ${b.slotTime}'.compareTo(_slotNowKey()) >=
                      0,
                )
                .toList()
              ..sort(
                (a, b) => '${a.slotDate}${a.slotTime}'.compareTo(
                  '${b.slotDate}${b.slotTime}',
                ),
              ),
      );
});

String _slotNowKey() {
  final now = CourtBooking.cdmxNow();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${CourtBooking.dateKey(now)} ${two(now.hour)}:${two(now.minute)}';
}

/// Reserva una cancha por slot. Si el server devuelve `clientSecret`
/// (anticipo > 0) presenta el PaymentSheet de Stripe; la reserva se
/// confirma por webhook. Devuelve el resultado del book.
Future<Map<String, dynamic>> bookCourtSlot({
  required String courtId,
  required String date,
  required String time,
  required String merchantName,
}) async {
  final res = await ApiClient.post('/api/courts/$courtId/book', {
    'date': date,
    'time': time,
  });
  final clientSecret = res['clientSecret'] as String?;
  if (clientSecret != null && clientSecret.isNotEmpty) {
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: merchantName,
        style: ThemeMode.dark,
      ),
    );
    await Stripe.instance.presentPaymentSheet();
  }
  return res;
}

/// Cancela la reserva propia — el server respeta la ventana de
/// cancelación y reembolsa el anticipo si aplica.
Future<void> cancelCourtBooking({
  required String courtId,
  required String date,
  required String time,
}) async {
  await ApiClient.del('/api/courts/$courtId/book?date=$date&time=$time');
}

// ─────────────────────────────────────────────────────────────────────
// Demo (sin Firebase) — canchas y slots en memoria.
// ─────────────────────────────────────────────────────────────────────

const mockCourts = <Court>[
  Court(
    id: 'central',
    branchId: 'default',
    name: 'Cancha Central',
    type: 'indoor',
    surface: 'Pasto sintético',
    capacity: 4,
    pricePerHour: 450,
    description: 'Cancha techada con iluminación profesional.',
  ),
  Court(
    id: 'norte',
    branchId: 'default',
    name: 'Cancha Norte',
    type: 'outdoor',
    surface: 'Césped',
    capacity: 4,
    pricePerHour: 350,
    description: 'Cancha exterior con vistas al jardín.',
  ),
  Court(
    id: 'sur',
    branchId: 'default',
    name: 'Cancha Sur',
    type: 'outdoor',
    surface: 'Pasto sintético',
    capacity: 4,
    pricePerHour: 400,
    slotMinutes: 90,
    description: 'Cancha exterior amplia, ideal para principiantes.',
  ),
];

List<CourtSlot> mockSlotsFor(String courtId, String date) {
  final court = mockCourts.firstWhere(
    (c) => c.id == courtId,
    orElse: () => mockCourts.first,
  );
  final step = court.slotMinutes ?? 60;
  final slots = <CourtSlot>[];
  // Rejilla 07:00–23:00; marca unos cuantos ocupados de forma estable.
  for (var start = 7 * 60; start + step <= 23 * 60; start += step) {
    final h = start ~/ 60;
    final m = start % 60;
    final end = start + step;
    final time =
        '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    final endTime =
        '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
    final taken = (start ~/ step + courtId.hashCode) % 5 == 0;
    final price = court.pricePerHour * step / 60;
    slots.add(
      CourtSlot(
        time: time,
        endTime: endTime,
        minutes: step,
        price: price,
        deposit: price * 0.5,
        available: !taken,
        reason: taken ? 'booked' : null,
      ),
    );
  }
  return slots;
}
