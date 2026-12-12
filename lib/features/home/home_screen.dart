import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/branch_plan_restricted_sheet.dart';
import '../../core/widgets/coach_avatar.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/branch.dart';
import '../../data/models/gym_class.dart';
import '../../data/repositories/gym_repositories.dart';
import '../branch_detail/providers/catalog_providers.dart';
import '../branch_detail/providers/reservation_provider.dart';
import '../branch_detail/widgets/class_detail_sheet.dart';
import '../checkin/widgets/checkin_sheet.dart';
import '../payments/providers/membership_provider.dart';
import '../trainers/providers/following_trainers_provider.dart';
import '../trainers/trainer_profile_screen.dart';
import 'providers/branch_providers.dart';
import 'providers/favorite_branches_provider.dart';
import 'providers/sponsor_ads_provider.dart';
import 'widgets/branch_card.dart';
import 'widgets/home_header.dart';
import 'widgets/sponsor_carousel.dart';
import 'widgets/weekly_summary_card.dart';
import '../shell/bottom_nav_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchesAsync = ref.watch(branchesProvider);

    return Stack(
      children: [
        const AmbientTopGlow(height: 330),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
        const HomeHeader(),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Mi sede favorita',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => ref.read(bottomNavIndexProvider.notifier).go(1),
              child: const Text('Ver todas'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        branchesAsync.when(
          loading: () => const Column(
            children: [_SkeletonCard(), SizedBox(height: 16), _SkeletonCard()],
          ),
          error: (error, _) => _ErrorCard(
            message: '$error',
            onRetry: () => ref.invalidate(branchesProvider),
          ),
          data: (branches) {
            final favorites = ref.watch(favoriteBranchesProvider);
            final member = ref.watch(memberProvider).value;
            final membership = ref.watch(membershipProvider);
            final memberBranch = member?.branchId;
            final planAllBranches = membership.allBranches;
            final currentPlanName = planNameFor(member?.planId ?? '');
            final memberBranchName = memberBranch != null
                ? branches
                    .where((b) => b.id == memberBranch)
                    .firstOrNull
                    ?.name
                : null;

            // Si el socio tiene plan mono-sede, solo su sede de registro es válida:
            final List<Branch> effectiveBranches;
            if (!planAllBranches &&
                memberBranch != null &&
                memberBranch.isNotEmpty) {
              final home = branches
                  .where((b) => b.id == memberBranch)
                  .firstOrNull;
              effectiveBranches = home != null ? [home] : const <Branch>[];
            } else {
              effectiveBranches = branches
                  .where((branch) => favorites.contains(branch.id))
                  .toList();
            }

            if (effectiveBranches.isEmpty) {
              return _EmptyFavoritesCard(
                onTap: () => ref.read(bottomNavIndexProvider.notifier).go(1),
              );
            }
            return Column(
              children: [
                for (var i = 0; i < effectiveBranches.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final isOutOfScope = !planAllBranches &&
                          memberBranch != null &&
                          effectiveBranches[i].id != memberBranch;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child:
                            Column(
                                  children: [
                                    BranchCard(
                                      branch: effectiveBranches[i],
                                      outOfScope: isOutOfScope,
                                      onTap: () => Navigator.of(context).pushNamed(
                                        '/branch',
                                        arguments: effectiveBranches[i],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _BranchCheckInButton(
                                      branchName: effectiveBranches[i].name,
                                      isOpen: effectiveBranches[i].isOpen,
                                      isOutOfScope: isOutOfScope,
                                      onTap: () {
                                        if (isOutOfScope) {
                                          BranchPlanRestrictedSheet.show(
                                            context,
                                            branch: effectiveBranches[i],
                                            memberBranchName: memberBranchName,
                                            currentPlanName: currentPlanName,
                                          );
                                        } else {
                                          CheckInSheet.show(
                                            context,
                                            branch: effectiveBranches[i],
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                )
                                .animate(
                                  delay: Duration(milliseconds: 140 + i * 100),
                                )
                                .fadeIn(duration: const Duration(milliseconds: 420))
                                .slideY(
                                  begin: 0.07,
                                  end: 0,
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOutCubic,
                                ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const _SponsorsSection()
            .animate(delay: const Duration(milliseconds: 100))
            .fadeIn(duration: const Duration(milliseconds: 420))
            .slideY(
              begin: 0.06,
              end: 0,
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
            ),
        const SizedBox(height: 24),
        const WeeklySummarySection()
            .animate(delay: const Duration(milliseconds: 120))
            .fadeIn(duration: const Duration(milliseconds: 420))
            .slideY(
              begin: 0.06,
              end: 0,
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
            ),
        const _UpcomingClassesSection(),
        const SizedBox(height: 26),
        const _MyTrainersSection(),
      ],
    ),
      ],
    );
  }
}

class _SponsorsSection extends ConsumerWidget {
  const _SponsorsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final adsAsync = ref.watch(sponsorAdsProvider);
    return adsAsync.maybeWhen(
      data: (_) {
        /// El carrusel es el espacio premium — máx. 5 lugares ocupados
        /// por antigüedad de compra; el excedente espera en Aliados.
        final carousel = ref.watch(carouselAdsProvider);
        if (carousel.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Club de beneficios',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                PressableScale(
                  onTap: () {
                    AppHaptics.selection();
                    ref.read(bottomNavIndexProvider.notifier).go(2);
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
                          'Ver aliados',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: brand.accent,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: brand.accent,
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

class _UpcomingClassesSection extends ConsumerWidget {
  const _UpcomingClassesSection();

  String _formatDateLabel(String dateKey) {
    final now = DateTime.now();
    final todayKey = GymClass.dateKey(now);
    final tomorrowKey = GymClass.dateKey(now.add(const Duration(days: 1)));
    if (dateKey == todayKey) return 'Hoy';
    if (dateKey == tomorrowKey) return 'Mañana';
    final parts = dateKey.split('-');
    if (parts.length == 3) return '${parts[2]}/${parts[1]}';
    return dateKey;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reserved = ref.watch(reservedClassesProvider);
    if (reserved.isEmpty) return const SizedBox.shrink();

    final brand = context.brand;
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];

    final entries = reserved
        .map((k) => k.split('|'))
        .where((p) => p.length == 3)
        .map((p) => (classId: p[0], branchId: p[1], dateKey: p[2]))
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    if (entries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mis próximas clases',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              BadgeChip(
                label: '${entries.length}',
                color: brand.accent,
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final entry = entries[i];
                final branch = branches
                    .where((b) => b.id == entry.branchId)
                    .firstOrNull;
                final classes = ref
                        .watch(branchClassesProvider(entry.branchId))
                        .value ??
                    const <GymClass>[];
                final gymClass = classes
                    .where((c) => c.id == entry.classId)
                    .firstOrNull;
                final title = gymClass?.name ?? 'Clase reservada';
                final timeLabel = gymClass != null
                    ? '${gymClass.timeRange} · ${gymClass.room}'
                    : _formatDateLabel(entry.dateKey);
                final subtitle = branch != null
                    ? '${branch.name} · $timeLabel'
                    : timeLabel;

                return PressableScale(
                  onTap: gymClass == null
                      ? null
                      : () {
                          ClassDetailSheet.show(
                            context,
                            gymClass,
                            date: entry.dateKey,
                          );
                        },
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: brand.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.event_available_rounded,
                            color: brand.accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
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
                        BadgeChip(
                          label: _formatDateLabel(entry.dateKey),
                          color: brand.accent,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MyTrainersSection extends ConsumerWidget {
  const _MyTrainersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final followed = ref.watch(followedTrainersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mis entrenadores', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (followed.isEmpty)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => ref.read(bottomNavIndexProvider.notifier).go(1),
            child: AppCard(
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          BrandConfig.logoIndigo.withValues(alpha: 0.32),
                          BrandConfig.logoViolet.withValues(alpha: 0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: BrandConfig.logoGradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds),
                      child: const Icon(
                        Icons.sports_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Aún no sigues a ningún entrenador',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Toca aquí para explorar tu sede, abrir el perfil de un '
                    'entrenador y tocar "Seguir" para verlo aquí.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'EXPLORAR SEDES',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: brand.accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: brand.accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: followed.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final trainer = followed[index];
                return PressableScale(
                  pressedScale: 0.96,
                  onTap: () => Navigator.of(context).pushNamed(
                    TrainerProfileScreen.routeName,
                    arguments: trainer,
                  ),
                  child: Container(
                    width: 152,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: brand.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: brand.cardBorder),
                    ),
                    child: Column(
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
                        BadgeChip(label: 'SIGUIENDO', color: brand.accent),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _EmptyFavoritesCard extends StatelessWidget {
  const _EmptyFavoritesCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    BrandConfig.logoPink.withValues(alpha: 0.32),
                    BrandConfig.logoViolet.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  colors: BrandConfig.logoGradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Aún no tienes sedes favoritas',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Toca aquí para explorar las sedes y marca tu favorita '
              'con el corazón para tenerla siempre a mano.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'EXPLORAR SEDES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: brand.accent,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: brand.accent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 192,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SkeletonBox(width: 120, height: 14, radius: 99)
                  .animate(onPlay: (c) => c.repeat())
                  .shimmer(
                    duration: const Duration(milliseconds: 1500),
                    colors: [brand.surface, brand.cardBorder, brand.surface],
                  ),
              const SizedBox(height: 10),
              SkeletonBox(height: 6, radius: 99)
                  .animate(onPlay: (controller) => controller.repeat())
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

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return AppCard(
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: brand.textSecondary, size: 30),
          const SizedBox(height: 10),
          Text(
            'No se pudo cargar el aforo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _BranchCheckInButton extends StatelessWidget {
  const _BranchCheckInButton({
    required this.branchName,
    required this.isOpen,
    required this.onTap,
    this.isOutOfScope = false,
  });

  final String branchName;
  final bool isOpen;
  final VoidCallback onTap;
  final bool isOutOfScope;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final canTap = isOutOfScope || isOpen;
    final fg = isOutOfScope
        ? BrandConfig.logoViolet
        : (isOpen ? brand.accent : brand.textSecondary);
    return PressableScale(
      onTap: canTap
          ? () {
              AppHaptics.medium();
              onTap();
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isOutOfScope
              ? brand.surface
              : (isOpen ? brand.accent.withValues(alpha: 0.12) : brand.surface),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isOutOfScope
                ? BrandConfig.logoViolet.withValues(alpha: 0.45)
                : (isOpen
                    ? brand.accent.withValues(alpha: 0.35)
                    : brand.cardBorder),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isOutOfScope
                  ? Icons.lock_outline_rounded
                  : (isOpen
                      ? Icons.qr_code_scanner_rounded
                      : Icons.lock_outline_rounded),
              size: 16,
              color: fg,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isOutOfScope
                    ? 'TU PLAN NO CUBRE ESTA SEDE'
                    : (isOpen
                        ? 'CHECK-IN · ${branchName.toUpperCase()}'
                        : 'CERRADA · ${branchName.toUpperCase()}'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: fg,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
