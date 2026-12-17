import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/cover_image.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/court.dart';
import '../home/providers/branch_providers.dart';
import 'court_schedule_screen.dart';
import 'providers/court_providers.dart';

/// Tab "Reservar" — lista de canchas del club. Tap → agenda de slots.
class CourtsScreen extends ConsumerStatefulWidget {
  const CourtsScreen({super.key});

  @override
  ConsumerState<CourtsScreen> createState() => _CourtsScreenState();
}

class _CourtsScreenState extends ConsumerState<CourtsScreen> {
  static const _filters = [
    ('all', 'Todas'),
    ('indoor', 'Techadas'),
    ('outdoor', 'Exteriores'),
  ];

  String _filter = 'all';
  bool _isGrid = false;

  String _typeLabel(Court court) => switch (court.type) {
    'outdoor' => 'EXTERIOR',
    _ => 'TECHADA',
  };

  bool _matchesFilter(Court court) => switch (_filter) {
    'indoor' => court.type != 'outdoor',
    'outdoor' => court.type == 'outdoor',
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final courtsAsync = ref.watch(courtsProvider);
    final bookings = ref.watch(myCourtBookingsProvider).value ?? const [];
    final upcoming = bookings.where((b) => b.isConfirmed).length;
    final activeBranch = ref.watch(activeBranchProvider);
    final courts = ref.watch(visibleCourtsProvider);
    final filtered = courts.where(_matchesFilter).toList();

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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _filters.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final (id, label) = _filters[index];
                                final selected = _filter == id;
                                return PressableScale(
                                  pressedScale: 0.95,
                                  onTap: () {
                                    AppHaptics.selection();
                                    setState(() => _filter = id);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? brand.accent
                                          : brand.surface,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? brand.background
                                            : brand.textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        PressableScale(
                          pressedScale: 0.92,
                          onTap: () {
                            AppHaptics.selection();
                            setState(() => _isGrid = !_isGrid);
                          },
                          child: Tooltip(
                            message: _isGrid
                                ? 'Vista en lista'
                                : 'Vista en cuadrícula',
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: brand.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: brand.cardBorder),
                              ),
                              child: Icon(
                                _isGrid
                                    ? Icons.view_agenda_outlined
                                    : Icons.grid_view_rounded,
                                size: 17,
                                color: brand.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      AppCard(
                        child: Text(
                          'No hay canchas en esta categoría.',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else if (_isGrid)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.86,
                            ),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final court = filtered[i];
                          final assetIndex = courts.indexOf(court);
                          return _CourtGridCard(
                            court: court,
                            imageAsset:
                                'assets/courts/court-${((assetIndex < 0 ? i : assetIndex) % 3) + 1}.jpg',
                            typeLabel: _typeLabel(court),
                            onTap: () {
                              AppHaptics.light();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      CourtScheduleScreen(court: court),
                                ),
                              );
                            },
                          )
                              .animate(
                                delay: Duration(milliseconds: 50 + i * 60),
                              )
                              .fadeIn(
                                duration: const Duration(milliseconds: 300),
                              );
                        },
                      )
                    else
                      for (var i = 0; i < filtered.length; i++) ...[
                        _CourtCard(
                          court: filtered[i],
                          imageAsset:
                              'assets/courts/court-${((courts.indexOf(filtered[i]) < 0 ? i : courts.indexOf(filtered[i])) % 3) + 1}.jpg',
                          typeLabel: _typeLabel(filtered[i]),
                          onTap: () {
                            AppHaptics.light();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    CourtScheduleScreen(court: filtered[i]),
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
                        if (i < filtered.length - 1) const SizedBox(height: 14),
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
    required this.imageAsset,
    required this.typeLabel,
    required this.onTap,
  });

  final Court court;
  final String imageAsset;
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
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(23),
              ),
              child: SizedBox(
                height: 118,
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
                      Image.asset(imageAsset, fit: BoxFit.cover),
                    ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
                    Positioned(
                      left: 14,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          typeLabel,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: Colors.white,
                          ),
                        ),
                      ),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          court.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: brand.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '\$${court.pricePerHour.toStringAsFixed(0)}/hr',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: brand.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [
                      if (court.surface.isNotEmpty) court.surface,
                      'Hasta ${court.capacity} jugadores',
                      if (court.slotMinutes != null)
                        'Slots de ${court.slotMinutes} min',
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: brand.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (court.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      court.description,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: brand.textSecondary.withValues(alpha: 0.8),
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    height: 42,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: brand.accent,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_available_rounded,
                          size: 16,
                          color: brand.background,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Reservar horario',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: brand.background,
                          ),
                        ),
                      ],
                    ),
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

class _CourtGridCard extends StatelessWidget {
  const _CourtGridCard({
    required this.court,
    required this.imageAsset,
    required this.typeLabel,
    required this.onTap,
  });

  final Court court;
  final String imageAsset;
  final String typeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.97,
      child: Container(
        decoration: BoxDecoration(
          color: brand.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: brand.cardBorder),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 98,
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
                      Image.asset(imageAsset, fit: BoxFit.cover),
                    ColoredBox(color: Colors.black.withValues(alpha: 0.24)),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: brand.background.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: brand.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        court.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: brand.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '\$${court.pricePerHour.toStringAsFixed(0)}/hr',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: brand.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          [
                            if (court.surface.isNotEmpty) court.surface,
                            '${court.capacity} jug.',
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            color: brand.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
