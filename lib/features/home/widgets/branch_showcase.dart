import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/badge_chip.dart';
import '../../../core/widgets/capacity_ring.dart';
import '../../../core/widgets/cover_image.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/models/branch.dart';
import '../../shell/bottom_nav_provider.dart';
import '../providers/branch_providers.dart';

/// Card del club en el Home — réplica de la card de RIR-HUB con foto,
/// aforo actual en vivo, ring de porcentaje y badge EN VIVO / CERRADA.
/// Tap → sheet con dirección, horario, estado y "Cómo llegar".
class BranchShowcaseCard extends ConsumerWidget {
  const BranchShowcaseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(activeBranchProvider);
    if (branch == null) return const SizedBox.shrink();
    final brand = context.brand;
    final ratio = branch.occupancy;
    final statusColor = branch.isOpen
        ? brand.occupancyLow
        : brand.occupancyHigh;

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () {
        AppHaptics.light();
        BranchDetailSheet.show(context, branch);
      },
      child: SizedBox(
        height: 158,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(
              url: branch.imageUrl,
              icon: Icons.sports_tennis_rounded,
            ),
            ColoredBox(
              color: Colors.black.withValues(alpha: 0.45),
            ),
            Positioned(
              left: 16,
              top: 16,
              right: 16,
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        branch.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: brand.accent,
                          height: 1.05,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: statusColor.withValues(alpha: 0.65)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LivePulseDot(color: statusColor, active: branch.isOpen),
                    const SizedBox(width: 6),
                    Text(
                      branch.isOpen ? 'EN VIVO' : 'CERRADA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'AFORO ACTUAL',
                          style: TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: branch.currentCapacity.toDouble(),
                          ),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (context, val, _) => Text(
                            '${val.round()}/${branch.maxCapacity} cupos',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.45),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Center(
                      child: CapacityRing(
                        value: ratio,
                        size: 38,
                        strokeWidth: 4,
                      ),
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

class _LivePulseDot extends StatelessWidget {
  const _LivePulseDot({required this.color, required this.active});

  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (!active) {
      return Icon(Icons.circle, size: 7, color: color);
    }
    return SizedBox(
      width: 11,
      height: 11,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.45),
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .scale(
                begin: const Offset(0.5, 0.5),
                end: const Offset(1.5, 1.5),
                duration: 1400.ms,
                curve: Curves.easeOut,
              )
              .fadeOut(duration: 1400.ms),
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ],
      ),
    );
  }
}

/// Sheet de detalle del club — dirección, horario, estado y acceso
/// directo a Maps cuando hay coordenadas.
class BranchDetailSheet extends StatelessWidget {
  const BranchDetailSheet({super.key, required this.branch});

  final Branch branch;

  static Future<void> show(BuildContext context, Branch branch) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BranchDetailSheet(branch: branch),
    );
  }

  Future<void> _openMaps() async {
    final uri = branch.hasLocation
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1'
            '&query=${branch.lat},${branch.lng}',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1'
            '&query=${Uri.encodeComponent(branch.address ?? branch.name)}',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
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
              Expanded(
                child: Text(
                  branch.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              BadgeChip(
                label: branch.isOpen ? 'ABIERTA' : 'CERRADA',
                color: branch.isOpen ? brand.occupancyLow : brand.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (branch.address != null && branch.address!.isNotEmpty)
            _DetailRow(
              icon: Icons.place_outlined,
              label: 'Dirección',
              value: branch.address!,
            ),
          if (branch.hoursLabel.isNotEmpty)
            _DetailRow(
              icon: Icons.schedule_rounded,
              label: 'Horario',
              value: branch.hoursLabel,
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PressableScale(
                  onTap: () {
                    AppHaptics.medium();
                    final container = ProviderScope.containerOf(context);
                    Navigator.of(context).pop();
                    container
                        .read(selectedBranchIdProvider.notifier)
                        .select(branch.id);
                    container.read(bottomNavIndexProvider.notifier).go(1);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: brand.accent,
                    ),
                    child: Center(
                      child: Text(
                        'VER CANCHAS DISPONIBLES',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: brand.readableOn(brand.accent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (branch.hasLocation ||
                  (branch.address?.isNotEmpty ?? false)) ...[
                const SizedBox(width: 10),
                PressableScale(
                  onTap: () {
                    AppHaptics.light();
                    _openMaps();
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: brand.accent.withValues(alpha: 0.12),
                      border: Border.all(
                        color: brand.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(Icons.directions_rounded, color: brand.accent),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: brand.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: brand.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: brand.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
