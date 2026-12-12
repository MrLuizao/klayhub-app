import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/branch.dart';
import '../../data/models/court.dart';
import '../home/providers/branch_providers.dart';
import 'court_schedule_screen.dart';
import 'providers/court_providers.dart';

/// Tab "Reservar" — lista de canchas del club. Tap → agenda de slots.
class CourtsScreen extends ConsumerWidget {
  const CourtsScreen({super.key});

  IconData _iconFor(Court court) => switch (court.type) {
    'outdoor' => Icons.wb_sunny_outlined,
    _ => Icons.roofing_rounded,
  };

  String _typeLabel(Court court) => switch (court.type) {
    'outdoor' => 'EXTERIOR',
    _ => 'TECHADA',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final courtsAsync = ref.watch(courtsProvider);
    final bookings = ref.watch(myCourtBookingsProvider).value ?? const [];
    final upcoming = bookings.where((b) => b.isConfirmed).length;
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
    final activeBranch = ref.watch(activeBranchProvider);
    final courts = ref.watch(visibleCourtsProvider);

    return Stack(
      children: [
        const AmbientTopGlow(height: 300),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reserva tu cancha',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeBranch != null
                            ? '${activeBranch.name} · Elige cancha, día y horario'
                            : 'Elige cancha, día y horario — confirma con anticipo',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (upcoming > 0)
                  BadgeChip(label: '$upcoming RESERVAS', color: brand.accent),
              ],
            ),
            const SizedBox(height: 20),
            // Selector de sede — visible desde ya aunque haya una sola
            // (refuerza el concepto comercial); con varias, cambia el filtro.
            if (branches.isNotEmpty) ...[
              _BranchSelector(
                branches: branches,
                activeId: activeBranch?.id,
                onSelect: (id) => ref
                    .read(selectedBranchIdProvider.notifier)
                    .select(id),
              ),
              const SizedBox(height: 16),
            ],
            courtsAsync.when(
              loading: () => const Column(
                children: [
                  _CourtSkeleton(),
                  SizedBox(height: 14),
                  _CourtSkeleton(),
                  SizedBox(height: 14),
                  _CourtSkeleton(),
                ],
              ),
              error: (error, _) => AppCard(
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: brand.textSecondary,
                      size: 30,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No se pudieron cargar las canchas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$error',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => ref.invalidate(courtsProvider),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
              data: (_) {
                if (courts.isEmpty) {
                  return AppCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.sports_tennis_rounded,
                          color: brand.textSecondary,
                          size: 34,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Aún no hay canchas disponibles',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'El club aún no publica su agenda de canchas.',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < courts.length; i++) ...[
                      _CourtCard(
                        court: courts[i],
                        icon: _iconFor(courts[i]),
                        typeLabel: _typeLabel(courts[i]),
                        onTap: () {
                          AppHaptics.light();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CourtScheduleScreen(court: courts[i]),
                            ),
                          );
                        },
                      )
                          .animate(delay: Duration(milliseconds: 90 + i * 80))
                          .fadeIn(duration: const Duration(milliseconds: 380))
                          .slideY(
                            begin: 0.06,
                            end: 0,
                            duration: const Duration(milliseconds: 460),
                            curve: Curves.easeOutCubic,
                          ),
                      if (i < courts.length - 1) const SizedBox(height: 14),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _CourtCard extends StatelessWidget {
  const _CourtCard({
    required this.court,
    required this.icon,
    required this.typeLabel,
    required this.onTap,
  });

  final Court court;
  final IconData icon;
  final String typeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.975,
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    brand.accent.withValues(alpha: 0.7),
                    brand.accentDark.withValues(alpha: 0.25),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(23),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: brand.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: brand.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(icon, size: 25, color: brand.accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                court.name,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: brand.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            BadgeChip(label: typeLabel, color: brand.accent),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (court.surface.isNotEmpty) court.surface,
                            'Hasta ${court.capacity} jugadores',
                            if (court.slotMinutes != null)
                              'Slots de ${court.slotMinutes} min',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: brand.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (court.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            court.description,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: brand.textSecondary.withValues(
                                alpha: 0.75,
                              ),
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${court.pricePerHour.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: brand.accent,
                        ),
                      ),
                      Text(
                        '/hora',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: brand.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [brand.accent, brand.accentDark],
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_available_rounded,
                              size: 13,
                              color: brand.readableOn(brand.accent),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'RESERVAR',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                                color: brand.readableOn(brand.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chips de sede — con una sola sede muestra el nombre como contexto;
/// con varias, el cliente cambia de sede y filtra sus canchas.
class _BranchSelector extends StatelessWidget {
  const _BranchSelector({
    required this.branches,
    required this.activeId,
    required this.onSelect,
  });

  final List<Branch> branches;
  final String? activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final multi = branches.length > 1;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: branches.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final branch = branches[index];
          final selected = branch.id == activeId;
          return PressableScale(
            pressedScale: 0.94,
            onTap: multi && !selected
                ? () {
                    AppHaptics.selection();
                    onSelect(branch.id);
                  }
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: selected
                    ? brand.accent.withValues(alpha: 0.16)
                    : brand.surface,
                border: Border.all(
                  color: selected
                      ? brand.accent.withValues(alpha: 0.6)
                      : brand.cardBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: selected ? brand.accent : brand.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    branch.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? brand.accent
                          : brand.textSecondary,
                    ),
                  ),
                  if (!branch.isOpen) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.lock_clock_rounded,
                      size: 12,
                      color: brand.textSecondary.withValues(alpha: 0.7),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CourtSkeleton extends StatelessWidget {
  const _CourtSkeleton();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 110,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SkeletonBox(width: 140, height: 14, radius: 99)
                  .animate(onPlay: (c) => c.repeat())
                  .shimmer(
                    duration: const Duration(milliseconds: 1500),
                    colors: [brand.surface, brand.cardBorder, brand.surface],
                  ),
              const SizedBox(height: 10),
              SkeletonBox(height: 6, radius: 99)
                  .animate(onPlay: (c) => c.repeat())
                  .shimmer(
                    duration: const Duration(milliseconds: 1500),
                    colors: [brand.surface, brand.cardBorder, brand.surface],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
