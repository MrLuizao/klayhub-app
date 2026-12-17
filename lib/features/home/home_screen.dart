import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/coach_avatar.dart';
import '../../core/widgets/cover_image.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../data/models/branch.dart';
import '../../data/models/court.dart';
import '../../data/models/trainer.dart';
import '../checkin/widgets/checkin_sheet.dart';
import '../court_reservations/court_schedule_screen.dart';
import '../court_reservations/providers/court_providers.dart';
import '../instructors/providers/following_trainers_provider.dart';
import '../instructors/providers/instructors_provider.dart';
import '../instructors/trainer_profile_screen.dart';
import '../shell/bottom_nav_provider.dart';
import 'providers/branch_providers.dart';
import 'providers/sponsor_ads_provider.dart';
import 'widgets/court_story_viewer.dart';
import 'widgets/home_header.dart';
import 'widgets/sponsor_carousel.dart';
import 'widgets/weekly_summary_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        const AmbientTopGlow(height: 330),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
            const HomeHeader(),
            const SizedBox(height: 24R),
            // Botones de acción principales (estilo Punto 30, sin sombras)
            Row(
              children: [
                const Expanded(child: _AccessPassTile()),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.sports_tennis_rounded,
                    title: 'Reservar',
                    subtitle: '',
                    primary: true,
                    onTap: () => ref.read(bottomNavIndexProvider.notifier).go(1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _CourtsCarouselSection(),
            const SizedBox(height: 24),
            const _SponsorsSection(),
            const _UpcomingBookingsSection(),
            const SizedBox(height: 24),
            const WeeklySummarySection(),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.primary = false,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final bg = primary ? brand.accent : brand.accentDark;
    final fg = primary ? brand.background : Colors.white;
    final subColor = primary
        ? brand.background.withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.78);
    final iconColor = primary ? brand.background : brand.accent;

    return PressableScale(
      onTap: onTap,
      pressedScale: 0.96,
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                      color: fg,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: subColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fg.withValues(alpha: 0.14),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccessPassTile extends ConsumerWidget {
  const _AccessPassTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(activeBranchProvider);
    if (branch == null) return const SizedBox.shrink();
    return _QuickActionTile(
      icon: Icons.qr_code_2_rounded,
      title: 'Pase QR',
      subtitle: '',
      onTap: () => CheckInSheet.show(context, branch: branch),
    );
  }
}

/// Reservas vigentes del socio — confirmed + pending_payment.
/// Tap abre la agenda de la cancha; botón cancelar libera el slot.
class _UpcomingBookingsSection extends ConsumerWidget {
  const _UpcomingBookingsSection();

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
        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Column(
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
          ),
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

class _CourtsCarouselSection extends ConsumerWidget {
  const _CourtsCarouselSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final courtsAsync = ref.watch(courtsProvider);
    final visibleCourts = ref.watch(visibleCourtsProvider);
    final branch = ref.watch(activeBranchProvider);

    return courtsAsync.maybeWhen(
      data: (_) {
        final courts = visibleCourts.where((c) => c.active).take(3).toList();
        if (courts.isEmpty && branch == null) return const SizedBox.shrink();

        final isOpen = branch?.isOpen ?? true;
        final statusColor = isOpen ? brand.occupancyLow : brand.occupancyHigh;
        final curCap = branch?.currentCapacity ?? 0;
        final maxCap = branch?.maxCapacity ?? 0;
        final ratio = branch?.occupancy ?? 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (branch != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: brand.cardBorder.withValues(alpha: 0.6)),
                    bottom: BorderSide(color: brand.cardBorder.withValues(alpha: 0.6)),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aforo en vivo · $curCap/$maxCap cupos (${(ratio * 100).round()}%)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: brand.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isOpen
                          ? (branch.hoursLabel.isNotEmpty
                                ? 'Abierto · ${branch.hoursLabel}'
                                : 'Abierto')
                          : 'Cerrado',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isOpen ? brand.textSecondary : statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (courts.isNotEmpty)
              SizedBox(
                height: 196,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: courts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final court = courts[index];
                    final assetPath = 'assets/courts/court-${(index % 3) + 1}.jpg';
                    return SizedBox(
                      width: 136,
                      child: PressableScale(
                        pressedScale: 0.96,
                        onTap: () {
                          AppHaptics.light();
                          CourtStoryViewer.show(
                            context,
                            courts: courts,
                            initialIndex: index,
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            decoration: BoxDecoration(
                              color: brand.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: brand.cardBorder),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (court.photoUrl.isNotEmpty)
                                  CoverImage(
                                    url: court.photoUrl,
                                    icon: Icons.sports_tennis_rounded,
                                  )
                                else
                                  Image.asset(assetPath, fit: BoxFit.cover),
                                ColoredBox(
                                  color: Colors.black.withValues(alpha: 0.32),
                                ),
                                Positioned(
                                  left: 12,
                                  right: 12,
                                  bottom: 12,
                                  child: Text(
                                    court.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _SponsorsSection extends ConsumerWidget {
  const _SponsorsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adsAsync = ref.watch(sponsorAdsProvider);
    return adsAsync.maybeWhen(
      data: (_) {
        final carousel = ref.watch(carouselAdsProvider);
        if (carousel.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Patrocinadores',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                PressableScale(
                  onTap: () {
                    AppHaptics.selection();
                    ref.read(bottomNavIndexProvider.notifier).go(3);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ver todos',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.brand.accent,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: context.brand.accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SponsorCarousel(ads: carousel),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// Instructores que el socio sigue — resueltos contra el catálogo real.
class _MyInstructorsSection extends ConsumerWidget {
  const _MyInstructorsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followedAsync = ref.watch(followedTrainersProvider);
    final following = ref.watch(followingTrainersProvider);
    final instructors =
        ref.watch(instructorsProvider).value ?? const <Trainer>[];

    /// Instructores disponibles para sugerir cuando no sigue a nadie.
    final suggestions = instructors
        .where((t) => !following.contains(t.id))
        .take(4)
        .toList();

    return followedAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (followed) {
        final showEmpty = followed.isEmpty && suggestions.isNotEmpty;
        if (followed.isEmpty && !showEmpty) return const SizedBox.shrink();
        final items = followed.isNotEmpty ? followed : suggestions;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              followed.isNotEmpty ? 'Mis instructores' : 'Instructores',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 156,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final trainer = items[index];
                  return _InstructorChip(
                    trainer: trainer,
                    isFollowing: following.contains(trainer.id),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InstructorChip extends ConsumerWidget {
  const _InstructorChip({required this.trainer, required this.isFollowing});

  final Trainer trainer;
  final bool isFollowing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    return PressableScale(
      pressedScale: 0.96,
      onTap: () {
        AppHaptics.light();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TrainerProfileScreen(trainer: trainer),
          ),
        );
      },
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: brand.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isFollowing
                ? brand.accent.withValues(alpha: 0.5)
                : brand.cardBorder,
          ),
        ),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: brand.accent.withValues(alpha: 0.55),
                      width: 1.6,
                    ),
                  ),
                  child: CoachAvatar(
                    avatar: trainer.avatar,
                    initials: trainer.initials,
                    size: 54,
                  ),
                ),
                if (!isFollowing)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: PressableScale(
                      pressedScale: 0.8,
                      onTap: () {
                        AppHaptics.medium();
                        ref
                            .read(followingTrainersProvider.notifier)
                            .toggle(trainer.id);
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: brand.accent,
                          border: Border.all(color: brand.background, width: 2),
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: 14,
                          color: brand.readableOn(brand.accent),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              trainer.name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: brand.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              trainer.specialty,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: brand.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            BadgeChip(
              label: isFollowing ? 'SIGUIENDO' : 'SEGUIR',
              color: isFollowing ? brand.accent : brand.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
