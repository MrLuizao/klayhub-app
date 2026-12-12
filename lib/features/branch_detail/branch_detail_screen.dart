import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/cover_image.dart';
import '../../core/widgets/hourly_forecast_chart.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/branch.dart';
import '../../data/models/gym_class.dart';
import '../../data/repositories/gym_repositories.dart';
import '../payments/providers/membership_provider.dart';
import 'providers/catalog_providers.dart';
import 'providers/reservation_provider.dart';
import '../checkin/widgets/checkin_sheet.dart';
import '../home/providers/ai_coach_provider.dart';
import '../home/providers/branch_providers.dart';
import '../home/providers/favorite_branches_provider.dart';
import '../support/support_actions.dart';
import '../support/support_chat_screen.dart';
import '../../core/widgets/branch_plan_restricted_sheet.dart';
import 'widgets/class_detail_sheet.dart';
import 'widgets/class_tile.dart';
import 'widgets/trainer_card.dart';
import '../trainers/trainer_profile_screen.dart';

class BranchDetailScreen extends ConsumerStatefulWidget {
  const BranchDetailScreen({super.key, required this.branch});

  static const routeName = '/branch';

  final Branch branch;

  @override
  ConsumerState<BranchDetailScreen> createState() => _BranchDetailScreenState();
}

class _BranchDetailScreenState extends ConsumerState<BranchDetailScreen> {
  int _selectedDay = 0;

  static const _dayLabels = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];

  (String, int) _dayFor(int offset) {
    final date = DateTime.now().add(Duration(days: offset));
    return (_dayLabels[date.weekday - 1], date.day);
  }

  /// Fecha `YYYY-MM-DD` del día seleccionado — la reserva es por
  /// ocurrencia, no por clase en abstracto.
  String get _selectedDate =>
      GymClass.dateKey(DateTime.now().add(Duration(days: _selectedDay)));

  /// Selecciona hasta 2 clases disponibles ideales según el horario habitual
  /// y la ventana de menor aforo del Coach IA.
  Map<String, String> _recommendedBadges({
    required List<GymClass> classes,
    required AiCoachData? coach,
    required Set<String> reserved,
    required String branchId,
    required bool outOfScope,
  }) {
    if (coach == null || outOfScope) return const {};
    final result = <String, String>{};
    final usualMin = coach.usualHour * 60;
    final bestMin = coach.bestHour * 60;

    final candidates = classes.where((c) {
      if (c.isFullFor(_selectedDate) || c.endedFor(_selectedDate)) return false;
      final key = ReservedClassesNotifier.keyOf(c.id, branchId, _selectedDate);
      return !reserved.contains(key);
    }).toList();

    // 1. Clase más cercana al horario habitual (±90 min)
    GymClass? bestHabit;
    var bestHabitDiff = 91;
    for (final c in candidates) {
      final diff = (c.startMinutes - usualMin).abs();
      if (diff < bestHabitDiff) {
        bestHabitDiff = diff;
        bestHabit = c;
      }
    }
    if (bestHabit != null) {
      result[bestHabit.id] = 'IDEAL PARA TU HORARIO';
    }

    // 2. Clase en ventana de menor aforo (±60 min)
    GymClass? bestQuiet;
    var bestQuietDiff = 61;
    for (final c in candidates) {
      if (result.containsKey(c.id)) continue;
      final diff = (c.startMinutes - bestMin).abs();
      if (diff < bestQuietDiff) {
        bestQuietDiff = diff;
        bestQuiet = c;
      }
    }
    if (bestQuiet != null) {
      result[bestQuiet.id] = 'HORARIO MENOR AFORO';
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final branch = widget.branch;
    final classesAsync = ref.watch(branchClassesProvider(branch.id));
    final trainersAsync = ref.watch(branchTrainersProvider(branch.id));
    final reserved = ref.watch(reservedClassesProvider);
    final coach = ref.watch(aiCoachProvider).value;
    final isFavorite = ref.watch(
      favoriteBranchesProvider.select((ids) => ids.contains(branch.id)),
    );

    /// Planes mono-sede: esta sede no la cubre su plan — los tiles se
    /// marcan y el botón de reserva queda bloqueado (server lo valida).
    final member = ref.watch(memberProvider).value;
    final memberBranch = member?.branchId;
    final currentPlanName = planNameFor(member?.planId ?? '');
    final allBranchesList =
        ref.watch(branchesProvider).value ?? const <Branch>[];
    final memberBranchName = memberBranch != null
        ? allBranchesList
            .where((b) => b.id == memberBranch)
            .firstOrNull
            ?.name
        : null;
    final planAllBranches = ref.watch(
      membershipProvider.select((m) => m.allBranches),
    );
    final outOfScope =
        !planAllBranches && memberBranch != null && branch.id != memberBranch;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 248,
            pinned: true,
            backgroundColor: brand.background,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: PressableScale(
                pressedScale: 0.88,
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.35),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: PressableScale(
                  pressedScale: 0.88,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SupportChatScreen(
                        initialContext: SupportContext(
                          screen: 'branch_detail',
                          label: branch.name,
                          entityId: branch.id,
                          suggestedPrompts: [
                            '¿Cuál es el mejor horario en ${branch.name}?',
                            '¿Qué clases tienen cupo hoy?',
                            '¿Mi plan incluye ${branch.name}?',
                          ],
                        ),
                      ),
                    ),
                  ),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.35),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: PressableScale(
                  pressedScale: 0.86,
                  onTap: () {
                    AppHaptics.medium();
                    if (outOfScope) {
                      BranchPlanRestrictedSheet.show(
                        context,
                        branch: branch,
                        memberBranchName: memberBranchName,
                        currentPlanName: currentPlanName,
                      );
                      return;
                    }
                    ref
                        .read(favoriteBranchesProvider.notifier)
                        .toggle(branch.id);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.35),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        outOfScope
                            ? Icons.lock_outline_rounded
                            : (isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded),
                        key: ValueKey<String>('${outOfScope}_$isFavorite'),
                        size: 17,
                        color: outOfScope
                            ? Colors.white.withValues(alpha: 0.6)
                            : (isFavorite ? brand.accent : Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CoverImage(url: branch.imageUrl),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          brand.background.withValues(alpha: 0.96),
                          Colors.black.withValues(alpha: 0.3),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          branch.name,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                            letterSpacing: -0.8,
                            color: Colors.white,
                          ),
                        ),
                        if (branch.address != null) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: branch.hasLocation
                                ? () => _BranchMapSheet.show(context, branch)
                                : null,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.place_rounded,
                                  size: 12,
                                  color: brand.accent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  branch.address!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: brand.accent,
                                    decoration: branch.hasLocation
                                        ? TextDecoration.underline
                                        : null,
                                    decorationColor: brand.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (branch.schedule != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 11,
                                  color: brand.accent,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  branch.schedule!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _OccupancyCard(branch: branch, outOfScope: outOfScope),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: 7,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final day = _dayFor(index);
                    final selected = index == _selectedDay;
                    return PressableScale(
                      enableHaptic: false,
                      onTap: () {
                        if (_selectedDay != index) {
                          AppHaptics.selection();
                          setState(() => _selectedDay = index);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: selected ? brand.accent : brand.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? brand.accent : brand.cardBorder,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: brand.accent.withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              day.$1,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                color: selected
                                    ? brand.readableOn(brand.accent)
                                    : brand.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${day.$2}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: selected
                                    ? brand.readableOn(brand.accent)
                                    : brand.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text(
                'Clases grupales',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          classesAsync.when(
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  children: [
                    _ClassSkeleton(),
                    SizedBox(height: 12),
                    _ClassSkeleton(),
                    SizedBox(height: 12),
                    _ClassSkeleton(),
                  ],
                ),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'No pudimos cargar las clases: $error',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            data: (classes) {
              final badges = _recommendedBadges(
                classes: classes,
                coach: coach,
                reserved: reserved,
                branchId: branch.id,
                outOfScope: outOfScope,
              );
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: ClassTile(
                      gymClass: classes[index],
                      date: _selectedDate,
                      outOfScope: outOfScope,
                      aiBadge: badges[classes[index].id],
                      reserved: reserved.contains(
                        ReservedClassesNotifier.keyOf(
                          classes[index].id,
                          branch.id,
                          _selectedDate,
                        ),
                      ),
                      onTap: () => ClassDetailSheet.show(
                        context,
                        classes[index],
                        date: _selectedDate,
                      ),
                    ),
                  ),
                  childCount: classes.length,
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Text(
                'Entrenadores en turno',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          trainersAsync.when(
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Row(
                  children: [
                    _TrainerSkeleton(),
                    SizedBox(width: 12),
                    _TrainerSkeleton(),
                    SizedBox(height: 12),
                    _TrainerSkeleton(),
                  ],
                ),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'No pudimos cargar los entrenadores: $error',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            data: (trainers) => SliverToBoxAdapter(
              child: SizedBox(
                height: 172,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: trainers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => TrainerCard(
                    trainer: trainers[index],
                    onTap: () => Navigator.of(context).pushNamed(
                      TrainerProfileScreen.routeName,
                      arguments: trainers[index],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 130)),
        ],
      ),
    );
  }
}

class _ClassSkeleton extends StatelessWidget {
  const _ClassSkeleton();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      height: 76,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Row(
        children: [
          SkeletonBox(width: 46, height: 34, radius: 10),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: double.infinity, height: 12),
                const SizedBox(height: 8),
                SkeletonBox(width: 120, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainerSkeleton extends StatelessWidget {
  const _TrainerSkeleton();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      width: 138,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Column(
        children: [
          SkeletonBox(width: 56, height: 56, radius: 99),
          const SizedBox(height: 10),
          SkeletonBox(width: double.infinity, height: 11),
          const SizedBox(height: 6),
          SkeletonBox(width: double.infinity, height: 9),
        ],
      ),
    );
  }
}

class _OccupancyCard extends ConsumerWidget {
  const _OccupancyCard({required this.branch, required this.outOfScope});

  final Branch branch;

  /// La sede no la cubre el plan del socio — el check-in aquí siempre
  /// se rechaza en el server (PLAN_BRANCH_RESTRICTED).
  final bool outOfScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final ratio = branch.occupancy;
    /// El check-in solo tiene sentido si la sede está abierta Y el plan
    /// del socio la cubre.
    final canCheckIn = branch.isOpen && !outOfScope;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AFORO · PRONÓSTICO POR HORA',
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(letterSpacing: 1.4),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Ahora ${branch.currentCapacity} de '
                      '${branch.maxCapacity} cupos',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: brand.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BadgeChip(
                label: brand.occupancyLabelFor(ratio),
                color: brand.occupancyFor(ratio),
              ),
            ],
          ),
          const SizedBox(height: 16),
          HourlyForecastChart(
            currentRatio: ratio,
            drift: (branch.id.hashCode % 9 - 4) / 100,
            forecast: ref.watch(todayForecastProvider(branch.id)).value,
          ),
          const SizedBox(height: 12),
          const ForecastLegend(),
          const SizedBox(height: 12),
          _BranchAiOccupancyStrip(
            branch: branch,
            outOfScope: outOfScope,
          ),
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (outOfScope) {
                final member = ref.read(memberProvider).value;
                final currentPlanName = planNameFor(member?.planId ?? '');
                final branches =
                    ref.read(branchesProvider).value ?? const <Branch>[];
                final memberBranch = member?.branchId;
                final memberBranchName = memberBranch != null
                    ? branches
                        .where((b) => b.id == memberBranch)
                        .firstOrNull
                        ?.name
                    : null;
                BranchPlanRestrictedSheet.show(
                  context,
                  branch: branch,
                  memberBranchName: memberBranchName,
                  currentPlanName: currentPlanName,
                );
              } else if (canCheckIn) {
                CheckInSheet.show(context, branch: branch);
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: canCheckIn
                    ? brand.accent.withValues(alpha: 0.12)
                    : brand.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: canCheckIn
                      ? brand.accent.withValues(alpha: 0.35)
                      : brand.cardBorder,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    canCheckIn
                        ? Icons.qr_code_scanner_rounded
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color: canCheckIn ? brand.accent : brand.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    outOfScope
                        ? 'TU PLAN NO CUBRE ESTA SEDE'
                        : branch.isOpen
                        ? 'CHECK-IN AQUÍ'
                        : 'SEDE CERRADA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: canCheckIn ? brand.accent : brand.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchMapSheet extends StatelessWidget {
  const _BranchMapSheet({required this.branch});

  final Branch branch;

  static void show(BuildContext context, Branch branch) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BranchMapSheet(branch: branch),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final center = LatLng(branch.lat!, branch.lng!);
    return Container(
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
          const SizedBox(height: 16),
          Text(
            branch.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          if (branch.address != null)
            Text(
              branch.address!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 240,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 15.5,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.rirhub.app',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 36,
                          color: brand.accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _NavButton(
                  icon: Icons.navigation_rounded,
                  label: 'WAZE',
                  onTap: () => launchUrl(
                    Uri.parse(
                      'https://waze.com/ul?ll=${branch.lat},${branch.lng}&navigate=yes',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _NavButton(
                  icon: Icons.map_rounded,
                  label: 'GOOGLE MAPS',
                  onTap: () => launchUrl(
                    Uri.parse(
                      'https://www.google.com/maps/search/?api=1&query=${branch.lat},${branch.lng}',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: brand.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: brand.accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: brand.accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: brand.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lectura predictiva de aforo y sugerencia de sede alternativa (1-tap)
/// dentro de `_OccupancyCard`.
class _BranchAiOccupancyStrip extends ConsumerWidget {
  const _BranchAiOccupancyStrip({
    required this.branch,
    required this.outOfScope,
  });

  final Branch branch;
  final bool outOfScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final forecast = ref.watch(todayForecastProvider(branch.id)).value;
    final coach = ref.watch(aiCoachProvider).value;
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
    final planAllBranches = ref.watch(
      membershipProvider.select((m) => m.allBranches),
    );
    final memberBranch = ref.watch(memberProvider).value?.branchId;

    // 1. Si esta sede está concurrida (>= 75%) y el plan cubre otra sede
    //    abierta con menor aforo, ofrecer salto directo 1-tap.
    Branch? calmerAlt;
    if (branch.isOpen && branch.occupancy >= 0.75 && !outOfScope) {
      final candidates = branches.where((b) {
        if (b.id == branch.id || !b.isOpen) return false;
        final accessible =
            planAllBranches || memberBranch == null || b.id == memberBranch;
        return accessible && b.occupancy + 0.12 < branch.occupancy;
      }).toList()
        ..sort((a, b) => a.occupancy.compareTo(b.occupancy));
      calmerAlt = candidates.firstOrNull;
    }

    if (calmerAlt != null) {
      final altPct = (calmerAlt.occupancy * 100).round();
      return PressableScale(
        pressedScale: 0.98,
        onTap: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => BranchDetailScreen(branch: calmerAlt!),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: brand.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: brand.accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: brand.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ahora está concurrida · ${calmerAlt.name} está al $altPct%',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: brand.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 17, color: brand.accent),
            ],
          ),
        ),
      );
    }

    // 2. Calcular mejor hora próxima en esta sede usando el pronóstico real,
    //    con fallback a la ventana del Coach IA.
    String? windowText;
    int? pctEstimate;
    if (forecast != null && forecast.length >= 23) {
      final peak = forecast.reduce((a, b) => a > b ? a : b);
      if (peak > 0) {
        final nowHour = DateTime.now().hour;
        final startHour = nowHour < 6 ? 6 : (nowHour > 21 ? 6 : nowHour);
        var bestHour = startHour;
        var bestRatio = 2.0;
        for (var h = startHour; h <= 21; h++) {
          final r = (forecast[h] / peak).clamp(0.0, 1.0);
          if (r < bestRatio) {
            bestRatio = r;
            bestHour = h;
          }
        }
        final from = '${bestHour.toString().padLeft(2, '0')}:00';
        final to = '${(bestHour + 1).toString().padLeft(2, '0')}:00';
        windowText = '$from - $to';
        pctEstimate = (bestRatio * 100).round();
      }
    } else if (coach != null) {
      windowText = coach.bestHourWindow;
      pctEstimate = coach.bestHourOccupancyPct;
    }

    if (windowText == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: brand.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brand.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 14, color: brand.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ventana óptima hoy: $windowText (~$pctEstimate% estimado)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: brand.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
