import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/models/branch.dart';
import '../../../data/models/court.dart';
import '../../../data/repositories/gym_repositories.dart';
import '../../court_reservations/providers/court_providers.dart';

class CheckInSheet extends ConsumerWidget {
  const CheckInSheet({super.key, this.branch});

  final Branch? branch;

  static Future<void> show(BuildContext context, {Branch? branch}) {
    final brand = context.brand;
    AppHaptics.medium();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: brand.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CheckInSheet(branch: branch),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final memberAsync = ref.watch(memberProvider);
    final member = memberAsync.value;
    final bookings = ref.watch(myCourtBookingsProvider).value ?? const [];
    final now = CourtBooking.cdmxNow();
    final today = CourtBooking.dateKey(now);
    final hasAccess =
        branch != null &&
        bookings.any((booking) {
          if (!booking.isConfirmed ||
              booking.branchId != branch!.id ||
              booking.slotDate != today) {
            return false;
          }
          final parts = booking.slotTime.split(':');
          if (parts.length != 2) return false;
          final hour = int.tryParse(parts[0]);
          final minute = int.tryParse(parts[1]);
          if (hour == null || minute == null) return false;
          final start = DateTime.utc(
            now.year,
            now.month,
            now.day,
            hour,
            minute,
          );
          return now.isAfter(start.subtract(const Duration(hours: 1))) &&
              now.isBefore(
                start.add(Duration(minutes: booking.durationMinutes)),
              );
        });

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: brand.cardBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Pase de acceso',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Muestra el QR de tu reserva confirmada en recepción',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (branch != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: brand.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: brand.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: brand.accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Acceso a ${branch!.name} · desde 1 h antes de tu reserva',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: brand.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (hasAccess && member != null && member.memberNumber.isNotEmpty)
              _MemberNumberCard(number: member.memberNumber)
            else
              AppCard(
                child: Text(
                  'Necesitas una reserva confirmada vigente en esta sede para ingresar. '
                  'El pase estará disponible una hora antes del horario reservado.',
                  style: TextStyle(color: brand.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Número de socio protagonista — recepción lo teclea en /checkin.
class _MemberNumberCard extends StatelessWidget {
  const _MemberNumberCard({this.number});

  final String? number;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final display = number ?? '—';
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NÚMERO DE SOCIO',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(letterSpacing: 1.6),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ingreso manual en recepción',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const Spacer(),
              Icon(Icons.badge_rounded, size: 22, color: brand.accent),
            ],
          ),
          const SizedBox(height: 18),

          /// QR del número de socio — recepción lo escanea o lo dicta.
          if (number != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: QrImageView(
                data: number!,
                version: QrVersions.auto,
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
          const SizedBox(height: 18),
          PressableScale(
            onTap: number == null
                ? null
                : () {
                    AppHaptics.selection();
                    Clipboard.setData(ClipboardData(text: number!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Número copiado'),
                      ),
                    );
                  },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: brand.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: brand.cardBorder),
              ),
              child: Text(
                display,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                  fontFamily: 'monospace',
                  color: brand.accent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Toca para copiar',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: brand.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
