import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/coach_avatar.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/trainer.dart';
import 'providers/following_trainers_provider.dart';
import 'providers/instructors_provider.dart';
import 'trainer_profile_screen.dart';

/// Tab "Instructores" — directores/profesores del club de padel.
/// Tap en la tarjeta abre el perfil; el corazón marca "siguiendo".
class InstructorsScreen extends ConsumerWidget {
  const InstructorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final instructorsAsync = ref.watch(instructorsProvider);
    final following = ref.watch(followingTrainersProvider);

    return Stack(
      children: [
        const AmbientTopGlow(height: 300),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
            Text(
              'Instructores',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Profesionales del club — clases,clinics y acompañamiento',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            instructorsAsync.when(
              loading: () => const _InstructorsSkeleton(),
              error: (error, _) => _ErrorCard(
                message: '$error',
                onRetry: () => ref.invalidate(instructorsProvider),
              ),
              data: (instructors) {
                if (instructors.isEmpty) {
                  return _EmptyCard(brand: brand);
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.72,
                      ),
                  itemCount: instructors.length,
                  itemBuilder: (context, index) {
                    final instructor = instructors[index];
                    return _InstructorTile(
                      instructor: instructor,
                      following: following.contains(instructor.id),
                      onTap: () {
                        AppHaptics.light();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                TrainerProfileScreen(trainer: instructor),
                          ),
                        );
                      },
                      onFollow: () {
                        AppHaptics.medium();
                        ref
                            .read(followingTrainersProvider.notifier)
                            .toggle(instructor.id);
                      },
                    )
                        .animate(
                          delay: Duration(milliseconds: 80 + index * 70),
                        )
                        .fadeIn(duration: const Duration(milliseconds: 380))
                        .slideY(
                          begin: 0.06,
                          end: 0,
                          duration: const Duration(milliseconds: 460),
                          curve: Curves.easeOutCubic,
                        );
                  },
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _InstructorTile extends StatelessWidget {
  const _InstructorTile({
    required this.instructor,
    required this.following,
    required this.onTap,
    required this.onFollow,
  });

  final Trainer instructor;
  final bool following;
  final VoidCallback onTap;
  final VoidCallback onFollow;

  Color _shiftColor(String shift, BrandConfig brand) => switch (shift) {
    'MAÑANA' => brand.occupancyMedium,
    'TARDE' => brand.accent,
    _ => const Color(0xFFA78BFA),
  };

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.96,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: brand.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: following
                ? brand.accent.withValues(alpha: 0.45)
                : brand.cardBorder,
          ),
        ),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: brand.accent.withValues(alpha: 0.55),
                      width: 1.6,
                    ),
                  ),
                  child: CoachAvatar(
                    avatar: instructor.avatar,
                    initials: instructor.initials,
                    size: 60,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: PressableScale(
                    pressedScale: 0.82,
                    onTap: onFollow,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: following ? brand.accent : brand.background,
                        border: Border.all(
                          color: brand.accent.withValues(alpha: 0.6),
                          width: 1.4,
                        ),
                      ),
                      child: Icon(
                        following
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 13,
                        color: following
                            ? brand.readableOn(brand.accent)
                            : brand.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              instructor.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: brand.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 3),
            Text(
              instructor.specialty,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: brand.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: _shiftColor(
                  instructor.shift,
                  brand,
                ).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: _shiftColor(
                    instructor.shift,
                    brand,
                  ).withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                instructor.shift,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: _shiftColor(instructor.shift, brand),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructorsSkeleton extends StatelessWidget {
  const _InstructorsSkeleton();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    Widget box(double h) => SkeletonBox(height: h, radius: 16)
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
          duration: const Duration(milliseconds: 1500),
          colors: [brand.surface, brand.cardBorder, brand.surface],
        );
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 0.72,
      children: [for (var i = 0; i < 4; i++) box(210)],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.brand});

  final BrandConfig brand;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Column(
        children: [
          Icon(
            Icons.sports_tennis_rounded,
            color: brand.textSecondary,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            'Aún no hay instructores',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'El club publicará a su equipo pronto.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: brand.textSecondary, size: 30),
          const SizedBox(height: 10),
          Text(
            'No se pudieron cargar los instructores',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
