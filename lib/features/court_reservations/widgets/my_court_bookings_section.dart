import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/badge_chip.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/models/branch.dart';
import '../../../data/models/court.dart';
import '../../home/providers/branch_providers.dart';
import '../court_schedule_screen.dart';
import '../providers/court_providers.dart';

/// Reservas vigentes del socio — confirmed + pending_payment.
/// Tap abre la agenda de la cancha; botón cancelar libera el slot.
class MyCourtBookingsSection extends ConsumerWidget {
  const MyCourtBookingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final bookingsAsync = ref.watch(myCourtBookingsProvider);
    final courts = ref.watch(courtsProvider).value ?? const <Court>[];
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];

    return bookingsAsync.maybeWhen(
      data: (bookings) {
        final upcoming = bookings
            .where((b) => b.isConfirmed || b.isPendingPayment)
            .toList();
        if (upcoming.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Mis reservas',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                BadgeChip(label: '${upcoming.length}', color: brand.accent),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < upcoming.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _BookingCard(
                booking: upcoming[i],
                court: courts
                    .where((c) => c.id == upcoming[i].courtId)
                    .firstOrNull,
                branch: branches
                    .where((b) => b.id == upcoming[i].branchId)
                    .firstOrNull,
              ),
            ],
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking, this.court, this.branch});

  final CourtBooking booking;
  final Court? court;
  final Branch? branch;

  String _dateLabel(String dateKey) {
    final d = DateTime.tryParse('${dateKey}T12:00:00');
    if (d == null) return dateKey;
    final now = CourtBooking.cdmxNow();
    final today = CourtBooking.dateKey(now);
    final tomorrow = CourtBooking.dateKey(now.add(const Duration(days: 1)));
    if (dateKey == today) return 'Hoy';
    if (dateKey == tomorrow) return 'Mañana';
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar reserva?'),
        content: Text(
          'Se liberará ${booking.courtName} el ${_dateLabel(booking.slotDate)} '
          'a las ${booking.slotTime}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    AppHaptics.medium();
    try {
      await cancelCourtBooking(
        courtId: booking.courtId,
        date: booking.slotDate,
        time: booking.slotTime,
      );
      AppHaptics.heavy();
      ref.invalidate(myCourtBookingsProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cancelar la reserva')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final pending = booking.isPendingPayment;
    return PressableScale(
      onTap: court == null
          ? null
          : () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CourtScheduleScreen(
                    court: court!,
                    initialDate: DateTime.tryParse(booking.slotDate),
                  ),
                ),
              );
            },
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: (pending ? brand.occupancyMedium : brand.accent)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                pending
                    ? Icons.hourglass_top_rounded
                    : Icons.event_available_rounded,
                color: pending ? brand.occupancyMedium : brand.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.courtName.isNotEmpty
                        ? booking.courtName
                        : (court?.name ?? 'Cancha'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_dateLabel(booking.slotDate)} · ${booking.slotTime} '
                    '(${booking.durationMinutes} min)'
                    '${branch != null ? ' · ${branch!.name}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: brand.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                BadgeChip(
                  label: pending ? 'PAGO PENDIENTE' : 'CONFIRMADA',
                  color: pending ? brand.occupancyMedium : brand.occupancyLow,
                ),
                const SizedBox(height: 6),
                PressableScale(
                  pressedScale: 0.9,
                  onTap: () => _cancel(context, ref),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: brand.occupancyHigh,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
