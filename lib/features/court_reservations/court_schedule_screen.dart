import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../core/branding/brand.dart';
import '../../core/firebase/api_client.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/cover_image.dart';
import '../../core/widgets/destructive_confirm_dialog.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/court.dart';
import '../home/providers/branch_providers.dart';
import 'providers/court_providers.dart';

/// Agenda de una cancha: selector de día + rejilla de slots.
/// Reservar un slot abre el sheet de confirmación con precio/anticipo;
/// el cobro va por Stripe PaymentSheet (el webhook confirma la reserva).
class CourtScheduleScreen extends ConsumerStatefulWidget {
  const CourtScheduleScreen({super.key, required this.court, this.initialDate});

  final Court court;

  /// Fecha inicial `YYYY-MM-DD` (deep links del chat de soporte).
  /// Si es null o fuera de ventana, arranca en hoy.
  final DateTime? initialDate;

  @override
  ConsumerState<CourtScheduleScreen> createState() =>
      _CourtScheduleScreenState();
}

class _CourtScheduleScreenState extends ConsumerState<CourtScheduleScreen> {
  late int _selectedDay;

  String _dateOptionLabel(int index) {
    final d = CourtBooking.cdmxNow().add(Duration(days: index));
    const weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    final wd = weekdays[(d.weekday - 1).clamp(0, 6)];
    final mo = months[(d.month - 1).clamp(0, 11)];
    if (index == 0) return 'Hoy · $wd ${d.day} $mo';
    if (index == 1) return 'Mañana · $wd ${d.day} $mo';
    return '$wd ${d.day} $mo';
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate;
    final today = CourtBooking.cdmxNow();
    _selectedDay = initial == null
        ? 0
        : DateTime.utc(initial.year, initial.month, initial.day)
              .difference(DateTime.utc(today.year, today.month, today.day))
              .inDays
              .clamp(0, 60);
  }

  String get _selectedDate {
    final days =
        (ref.read(clubConfigProvider).value?.bookingWindowDays ?? 8).clamp(
          1,
          60,
        ) +
        1;
    final d = CourtBooking.cdmxNow().add(
      Duration(days: _selectedDay.clamp(0, days - 1)),
    );
    return CourtBooking.dateKey(d);
  }

  String _dayMonth(String date) =>
      '${date.substring(8, 10)}/${date.substring(5, 7)}';

  String _formatMoney(double v) =>
      '\$${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final court = widget.court;
    final club = ref.watch(clubConfigProvider).value ?? const ClubConfig();
    final days = club.bookingWindowDays.clamp(1, 60) + 1;
    final selectedDay = _selectedDay.clamp(0, days - 1);
    final selectedDate = CourtBooking.dateKey(
      CourtBooking.cdmxNow().add(Duration(days: selectedDay)),
    );
    final slotsAsync = ref.watch(
      courtSlotsProvider((courtId: court.id, date: selectedDate)),
    );
    final myBookings =
        ref.watch(myCourtBookingsProvider).value ?? const <CourtBooking>[];
    final myByKey = {for (final booking in myBookings) booking.key: booking};
    final branch = ref.watch(activeBranchProvider);

    return Scaffold(
      body: Stack(
        children: [
          const AmbientTopGlow(height: 280),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: brand.background,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: PressableScale(
                    pressedScale: 0.88,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: brand.surface,
                        border: Border.all(color: brand.cardBorder),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  court.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(23),
                          ),
                          child: SizedBox(
                            height: 124,
                            width: double.infinity,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (court.photoUrl.isNotEmpty)
                                  CoverImage(
                                    url: court.photoUrl,
                                    icon: Icons.sports_tennis_rounded,
                                  )
                                else
                                  Image.asset(
                                    'assets/courts/court-1.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                ColoredBox(
                                  color: Colors.black.withValues(alpha: 0.22),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (branch != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 13,
                                        color: brand.accent,
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        child: Text(
                                          branch.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: brand.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _HeaderChip(
                                    icon: Icons.sell_outlined,
                                    label:
                                        '${_typeLabel(court.type)} · ${court.surface}',
                                  ),
                                  _HeaderChip(
                                    icon: Icons.attach_money_rounded,
                                    label:
                                        '${_formatMoney(court.pricePerHour)}/hora',
                                  ),
                                  _HeaderChip(
                                    icon: Icons.group_outlined,
                                    label: 'Hasta ${court.capacity}',
                                  ),
                                ],
                              ),
                              if (court.description.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  court.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: brand.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: brand.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: brand.cardBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedDay.clamp(0, days - 1),
                        isExpanded: true,
                        dropdownColor: brand.surface,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: brand.accent,
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: brand.textPrimary,
                        ),
                        onChanged: (val) {
                          if (val != null) _selectDay(val);
                        },
                        items: [
                          for (var i = 0; i < days; i++)
                            DropdownMenuItem<int>(
                              value: i,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 15,
                                    color: brand.accent,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(_dateOptionLabel(i)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Horarios · ${_dayMonth(_selectedDate)}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        'Slots de ${slotsAsync.value?.slotMinutes ?? club.slotMinutes} min',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: brand.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              slotsAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Column(
                      children: [
                        _SlotSkeleton(),
                        SizedBox(height: 10),
                        _SlotSkeleton(),
                        SizedBox(height: 10),
                        _SlotSkeleton(),
                      ],
                    ),
                  ),
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(
                      'No pudimos cargar los horarios: $error',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                data: (resp) {
                  if (resp.slots.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: AppCard(
                          child: Column(
                            children: [
                              Icon(
                                Icons.event_busy_rounded,
                                color: brand.textSecondary,
                                size: 30,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Sin horarios este día',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'El club no abre ${_dayMonth(_selectedDate)} o no hay slots configurados.',
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  final visibleSlots = resp.slots.where((s) {
                    final key = '${court.id}|$_selectedDate|${s.time}';
                    final mine = myByKey.containsKey(key);
                    return mine || s.reason != 'past';
                  }).toList();

                  if (visibleSlots.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: AppCard(
                          child: Column(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                color: brand.accent,
                                size: 30,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Ya pasaron los horarios de hoy',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Selecciona mañana para ver los horarios disponibles.',
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              if (days > 1 && _selectedDay == 0) ...[
                                const SizedBox(height: 14),
                                PressableScale(
                                  onTap: () => setState(() => _selectedDay = 1),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: brand.accent,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Ver horarios de mañana',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: brand.background,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 140),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.35,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final slot = visibleSlots[index];
                        final key = '${court.id}|$_selectedDate|${slot.time}';
                        final booking = myByKey[key];
                        final mine = booking != null;
                        return _SlotTile(
                          slot: slot,
                          mine: mine,
                          pending: booking?.isPendingPayment ?? false,
                          formatMoney: _formatMoney,
                          onTap: slot.available || mine
                              ? () => _onSlotTap(slot, booking)
                              : null,
                        );
                      }, childCount: visibleSlots.length),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _selectDay(int index) {
    if (_selectedDay == index) return;
    AppHaptics.selection();
    setState(() => _selectedDay = index);
  }

  String _typeLabel(String type) => type == 'outdoor' ? 'Exterior' : 'Techada';

  Future<void> _onSlotTap(CourtSlot slot, CourtBooking? booking) async {
    if (booking != null && !booking.isPendingPayment) {
      await _cancelBooking(slot);
      return;
    }
    final date = _selectedDate;
    await _BookingSheet.show(
      context,
      court: widget.court,
      date: date,
      slot: slot,
      formatMoney: _formatMoney,
      retryPayment: booking?.isPendingPayment ?? false,
    );
    if (!mounted) return;
    ref.invalidate(myCourtBookingsProvider);
    ref.invalidate(courtSlotsProvider((courtId: widget.court.id, date: date)));
  }

  Future<void> _cancelBooking(CourtSlot slot) async {
    final confirmed = await DestructiveConfirmDialog.show(
      context,
      icon: Icons.event_busy_rounded,
      title: '¿Cancelar reserva?',
      message:
          'Se liberará ${widget.court.name} el ${_dayMonth(_selectedDate)} a las ${slot.time}. '
          'El anticipo se reembolsa si estás dentro de la ventana de cancelación.',
      cancelLabel: 'Volver',
      confirmLabel: 'Sí, cancelar',
    );
    if (!confirmed || !mounted) return;
    AppHaptics.medium();
    try {
      await cancelCourtBooking(
        courtId: widget.court.id,
        date: _selectedDate,
        time: slot.time,
      );
      AppHaptics.heavy();
      ref.invalidate(myCourtBookingsProvider);
      ref.invalidate(
        courtSlotsProvider((courtId: widget.court.id, date: _selectedDate)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException
                ? (e.serverMessage ?? 'No se pudo cancelar la reserva')
                : 'No se pudo cancelar la reserva',
          ),
        ),
      );
    }
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: brand.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.mine,
    required this.pending,
    required this.formatMoney,
    required this.onTap,
  });

  final CourtSlot slot;
  final bool mine;
  final bool pending;
  final String Function(double) formatMoney;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final enabled = onTap != null;

    return PressableScale(
      onTap: onTap,
      pressedScale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: mine
              ? Color.alphaBlend(
                  brand.accent.withValues(alpha: 0.10),
                  brand.surface,
                )
              : slot.available
              ? brand.surface
              : brand.surface.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: mine
                ? brand.accent.withValues(alpha: 0.6)
                : slot.available
                ? brand.cardBorder
                : brand.cardBorder.withValues(alpha: 0.5),
            width: mine ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              slot.time,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: !enabled && !mine
                    ? brand.textSecondary.withValues(alpha: 0.6)
                    : brand.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${slot.minutes} min',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: brand.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              mine
                  ? pending
                        ? 'PAGO PENDIENTE'
                        : 'TUYO'
                  : slot.available
                  ? formatMoney(slot.price)
                  : _unavailableLabel(slot.reason),
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
                color: mine
                    ? brand.accent
                    : slot.available
                    ? brand.occupancyLow
                    : brand.textSecondary.withValues(alpha: 0.6),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _unavailableLabel(String? reason) => switch (reason) {
    'booked' => 'OCUPADO',
    'blocked' => 'BLOQUEADO',
    'past' => 'PASÓ',
    _ => '—',
  };
}

class _SlotSkeleton extends StatelessWidget {
  const _SlotSkeleton();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return SkeletonBox(height: 74, radius: 16)
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
          duration: const Duration(milliseconds: 1500),
          colors: [brand.surface, brand.cardBorder, brand.surface],
        );
  }
}

/// Sheet de confirmación de reserva — muestra precio total, anticipo
/// (Stripe) y saldo en recepción; al confirmar llama `bookCourtSlot`
/// que presenta el PaymentSheet cuando hay `clientSecret`.
class _BookingSheet extends ConsumerStatefulWidget {
  const _BookingSheet({
    required this.court,
    required this.date,
    required this.slot,
    required this.formatMoney,
    required this.retryPayment,
  });

  final Court court;
  final String date;
  final CourtSlot slot;
  final String Function(double) formatMoney;
  final bool retryPayment;

  static Future<void> show(
    BuildContext context, {
    required Court court,
    required String date,
    required CourtSlot slot,
    required String Function(double) formatMoney,
    required bool retryPayment,
  }) {
    AppHaptics.medium();
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BookingSheet(
        court: court,
        date: date,
        slot: slot,
        formatMoney: formatMoney,
        retryPayment: retryPayment,
      ),
    );
  }

  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  bool _busy = false;
  bool _paid = false;
  bool _confirmed = false;
  String? _error;

  String get _dateLabel {
    final d = DateTime.tryParse('${widget.date}T12:00:00');
    if (d == null) return widget.date;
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
    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
  }

  Future<void> _confirm() async {
    if (_busy || _paid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await bookCourtSlot(
        courtId: widget.court.id,
        date: widget.date,
        time: widget.slot.time,
        merchantName: context.brand.appName,
      );
      if (!mounted) return;
      AppHaptics.heavy();
      setState(() {
        _busy = false;
        _paid = true;
        _confirmed = res['status'] == 'confirmed';
      });
    } on StripeException catch (e) {
      if (!mounted) return;
      if (e.error.code == FailureCode.Canceled) {
        setState(() => _busy = false);
      } else {
        setState(() {
          _busy = false;
          _error = e.error.localizedMessage ?? 'Pago rechazado';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiException
            ? (e.serverMessage ?? 'No se pudo completar la reserva')
            : 'No se pudo completar la reserva';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final slot = widget.slot;
    final balance = slot.price - slot.deposit;
    final needsPayment = slot.deposit > 0;

    return Container(
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: brand.cardBorder),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: brand.cardBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: brand.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: brand.accent.withValues(alpha: 0.4),
                  ),
                ),
                child: Icon(
                  Icons.sports_tennis_rounded,
                  size: 26,
                  color: brand.accent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.court.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: brand.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_dateLabel · ${slot.time} – ${slot.endTime}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: brand.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: brand.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: brand.cardBorder),
            ),
            child: Column(
              children: [
                _PriceRow(
                  label: 'Precio del slot',
                  value: widget.formatMoney(slot.price),
                ),
                const SizedBox(height: 8),
                _PriceRow(
                  label: needsPayment ? 'Anticipo ahora (Stripe)' : 'Anticipo',
                  value: widget.formatMoney(slot.deposit),
                  highlight: needsPayment,
                ),
                if (balance > 0) ...[
                  const SizedBox(height: 8),
                  _PriceRow(
                    label: 'Saldo en recepción',
                    value: widget.formatMoney(balance),
                  ),
                ],
              ],
            ),
          ),
          if (needsPayment) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: brand.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.retryPayment
                        ? 'Tu horario sigue apartado. Reintenta el pago antes de que venza.'
                        : 'El horario se aparta mientras completas el pago.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: brand.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: brand.occupancyHigh.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: brand.occupancyHigh.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 15,
                    color: brand.occupancyHigh,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        color: brand.occupancyHigh,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (_paid)
            Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: brand.occupancyLow.withValues(alpha: 0.14),
                border: Border.all(
                  color: brand.occupancyLow.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 19,
                    color: brand.occupancyLow,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    needsPayment && !_confirmed
                        ? 'PAGO ENVIADO · CONFIRMANDO'
                        : '¡CANCHA RESERVADA!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: brand.occupancyLow,
                    ),
                  ),
                ],
              ),
            )
          else
            PressableScale(
              onTap: _busy ? null : _confirm,
              pressedScale: 0.96,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: brand.accent,
                ),
                child: _busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: brand.readableOn(brand.accent),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            needsPayment
                                ? Icons.payment_rounded
                                : Icons.event_available_rounded,
                            size: 18,
                            color: brand.readableOn(brand.accent),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.retryPayment
                                ? 'REINTENTAR PAGO'
                                : needsPayment
                                ? 'PAGAR ANTICIPO Y RESERVAR'
                                : 'RESERVAR CANCHA',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                              color: brand.readableOn(brand.accent),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _busy || _paid
                  ? null
                  : () => Navigator.of(context).pop(),
              child: Text(
                _paid ? 'LISTO' : 'CANCELAR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: brand.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: brand.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: highlight ? brand.accent : brand.textPrimary,
          ),
        ),
      ],
    );
  }
}
