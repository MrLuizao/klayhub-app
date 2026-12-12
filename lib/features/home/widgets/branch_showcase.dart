import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/badge_chip.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/models/branch.dart';
import '../../shell/bottom_nav_provider.dart';
import '../providers/branch_providers.dart';

/// Card "Tu sede" del Home — la sede es parte del valor comercial del
/// club aunque en fase A haya una sola. Tap → sheet con dirección,
/// horario, estado y "Cómo llegar".
class BranchShowcaseCard extends ConsumerWidget {
  const BranchShowcaseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(activeBranchProvider);
    if (branch == null) return const SizedBox.shrink();
    final brand = context.brand;

    return PressableScale(
      onTap: () {
        AppHaptics.light();
        BranchDetailSheet.show(context, branch);
      },
      pressedScale: 0.975,
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto de la sede (si el B2B cargó image_url) sobre halo de marca.
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(23),
              ),
              child: SizedBox(
                height: 110,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (branch.imageUrl != null && branch.imageUrl!.isNotEmpty)
                      Image.network(
                        branch.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _BranchFallback(),
                      )
                    else
                      const _BranchFallback(),
                    // Legibilidad + badge de estado.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.05),
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      bottom: 12,
                      child: BadgeChip(
                        label: branch.isOpen ? 'ABIERTA' : 'CERRADA',
                        color: branch.isOpen
                            ? brand.occupancyLow
                            : brand.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          branch.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: brand.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (branch.address != null &&
                            branch.address!.isNotEmpty)
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 13,
                                color: brand.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  branch.address!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: brand.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        if (branch.hoursLabel.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: brand.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Horario ${branch.hoursLabel}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: brand.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: brand.accent.withValues(alpha: 0.12),
                      border: Border.all(
                        color: brand.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sports_tennis_rounded,
                          size: 13,
                          color: brand.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'VER CANCHAS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: brand.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (branch.maxCapacity > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 15,
                      color: brand.accent,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Aforo en vivo · ${branch.currentCapacity}/${branch.maxCapacity}',
                      style: TextStyle(
                        color: brand.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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

class _BranchFallback extends StatelessWidget {
  const _BranchFallback();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            brand.accent.withValues(alpha: 0.4),
            brand.accentDark.withValues(alpha: 0.2),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.location_city_rounded,
          size: 44,
          color: brand.accent.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

/// Sheet de detalle de la sede — dirección, horario, estado y acceso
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
                      gradient: LinearGradient(
                        colors: [brand.accent, brand.accentDark],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'VER CANCHAS DE ESTA SEDE',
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
