import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/branding/brand.dart';
import '../../../core/config/app_config.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/badge_chip.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/repositories/gym_repositories.dart';
import '../../rewards/providers/loyalty_providers.dart';
import '../../shell/bottom_nav_provider.dart';
import '../providers/ai_coach_provider.dart';

/// Racha semanal y meta minimalista, alineada con los bloques del Home.
class WeeklySummarySection extends ConsumerStatefulWidget {
  const WeeklySummarySection({super.key});

  static const _dayLabels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  ConsumerState<WeeklySummarySection> createState() =>
      _WeeklySummarySectionState();
}

class _WeeklySummarySectionState extends ConsumerState<WeeklySummarySection> {
  bool _applyingGoal = false;

  Future<void> _applySuggestedGoal(int suggestedGoal) async {
    if (_applyingGoal) return;
    AppHaptics.medium();
    setState(() => _applyingGoal = true);
    try {
      await setWeeklyGoal(ref, suggestedGoal);
      ref.invalidate(aiCoachProvider);
      if (!mounted) return;
      AppHaptics.heavy();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Meta semanal ajustada a $suggestedGoal días. ¡Vamos por esos +50 pts!',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _applyingGoal = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final member = ref.watch(memberProvider).value;
    final goal = AppConfig.firebaseActive
        ? (member?.weeklyGoal ?? 4)
        : ref.watch(demoWeeklyGoalProvider);
    final visited = ref.watch(weekVisitedDaysProvider);
    final coachAsync = ref.watch(aiCoachProvider);

    final now = DateTime.now();
    final todayIndex = now.weekday - 1;
    final monday = now.subtract(Duration(days: todayIndex));
    final visits = visited.where((d) => d <= todayIndex).length;
    final remaining = (goal - visits).clamp(0, goal);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 19,
                color: brand.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Racha y meta semanal',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: brand.textPrimary,
                  ),
                ),
              ),
              PressableScale(
                onTap: () {
                  AppHaptics.selection();
                  ref.read(bottomNavIndexProvider.notifier).go(4);
                },
                child: BadgeChip(
                  label: '$visits/$goal VISITAS',
                  color: brand.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (visits / goal).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: brand.background,
              valueColor: AlwaysStoppedAnimation(brand.accent),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            remaining == 0
                ? 'Meta cumplida · +${getGoalBonusPoints(goal)} pts asegurados'
                : 'Te ${remaining == 1 ? 'falta 1 visita' : 'faltan $remaining visitas'} para tu bono (+${getGoalBonusPoints(goal)} pts)',
            style: TextStyle(
              fontSize: 11.5,
              color: remaining == 0 ? brand.accent : brand.textSecondary,
              fontWeight: remaining == 0 ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _DayPill(
                    label: WeeklySummarySection._dayLabels[i],
                    number: monday.add(Duration(days: i)).day,
                    visited: visited.contains(i),
                    isToday: i == todayIndex,
                    isFuture: i > todayIndex,
                  ),
                ),
              ],
            ],
          ),
          if (AppConfig.enableAiCoachInsights)
            coachAsync.maybeWhen(
              data: (coach) {
                final occColor = brand.occupancyFor(
                  coach.bestHourOccupancyPct / 100,
                );
                return Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: brand.cardBorder.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 15,
                            color: brand.accent,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Mejor horario hoy: ${coach.bestHourWindow}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: brand.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '~${coach.bestHourOccupancyPct}% aforo',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: occColor,
                            ),
                          ),
                        ],
                      ),
                      if (coach.suggestedGoal != null &&
                          coach.suggestedGoal != goal) ...[
                        const SizedBox(height: 10),
                        PressableScale(
                          onTap: _applyingGoal
                              ? null
                              : () => _applySuggestedGoal(coach.suggestedGoal!),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: brand.accentDark,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _applyingGoal
                                  ? 'Ajustando meta...'
                                  : 'Ajustar meta a ${coach.suggestedGoal} días',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.number,
    required this.visited,
    required this.isToday,
    required this.isFuture,
  });

  final String label;
  final int number;
  final bool visited;
  final bool isToday;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Opacity(
      opacity: isFuture ? 0.45 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        decoration: BoxDecoration(
          color: isToday ? brand.accent : brand.background,
          borderRadius: BorderRadius.circular(16),
          border: isToday ? null : Border.all(color: brand.cardBorder),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isToday ? brand.background : brand.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: visited
                    ? (isToday
                          ? brand.background.withValues(alpha: 0.16)
                          : brand.accent.withValues(alpha: 0.2))
                    : (isToday ? Colors.white : brand.surface),
              ),
              child: Center(
                child: visited
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: isToday ? brand.background : brand.accent,
                      )
                    : Text(
                        '$number',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: isToday ? brand.background : brand.textPrimary,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
