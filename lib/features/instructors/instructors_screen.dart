import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/coach_avatar.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/skeleton_box.dart';
import '../../data/models/trainer.dart';
import 'class_detail_screen.dart';
import 'providers/instructors_provider.dart';
import 'trainer_profile_screen.dart';
import 'widgets/class_story_viewer.dart';

/// Tab "Clases" — estructura minimalista estilo Spotify:
/// chips de filtro, cuadrícula 2 columnas de 6 bloques y carruseles cuadrados.
class InstructorsScreen extends ConsumerStatefulWidget {
  const InstructorsScreen({super.key});

  @override
  ConsumerState<InstructorsScreen> createState() => _InstructorsScreenState();
}

class _InstructorsScreenState extends ConsumerState<InstructorsScreen> {
  String _filter = 'todas';

  static const _filters = [
    ('todas', 'Todas'),
    ('grupal', 'Grupales'),
    ('particular', 'Particulares'),
    ('clinic', 'Clinics'),
  ];

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final instructorsAsync = ref.watch(instructorsProvider);

    final programs = _filter == 'todas'
        ? clubClassPrograms
        : clubClassPrograms.where((p) => p.category == _filter).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
      children: [
        // Chips superiores tipo Spotify (Todas, Grupales, Particulares, Clinics)
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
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
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? brand.accent : brand.surface,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? brand.background : brand.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // Grid 2 columnas minimalista de bloques de clases (6 bloques en "Todas")
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 58,
          ),
          itemCount: programs.length,
          itemBuilder: (context, index) {
            final program = programs[index];
            return _MiniClassTile(
              program: program,
              onTap: () {
                AppHaptics.light();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ClassDetailScreen(program: program),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 28),

        // Carrusel horizontal en formato historias (como en Home)
        Text(
          'Recomendadas para ti',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: clubClassPrograms.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final program = clubClassPrograms[index];
              return _StoryProgramCard(
                program: program,
                onTap: () {
                  AppHaptics.light();
                  ClassStoryViewer.show(
                    context,
                    programs: clubClassPrograms,
                    initialIndex: index,
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 28),

        // Carrusel horizontal de profesores del club
        Text(
          'Staff',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 14),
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
            return SizedBox(
              height: 196,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: instructors.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final instructor = instructors[index];
                  return _SquareInstructorCard(
                    instructor: instructor,
                    onTap: () {
                      AppHaptics.light();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TrainerProfileScreen(trainer: instructor),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MiniClassTile extends StatelessWidget {
  const _MiniClassTile({required this.program, required this.onTap});

  final ClubClassProgram program;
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
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(
              width: 58,
              height: 58,
              child: Image.asset(program.imageAsset, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  program.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    color: brand.textPrimary,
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

class _StoryProgramCard extends StatelessWidget {
  const _StoryProgramCard({required this.program, required this.onTap});

  final ClubClassProgram program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return SizedBox(
      width: 136,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.96,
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
                Image.asset(program.imageAsset, fit: BoxFit.cover),
                ColoredBox(color: Colors.black.withValues(alpha: 0.32)),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Text(
                    program.title,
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
  }
}

class _SquareInstructorCard extends StatelessWidget {
  const _SquareInstructorCard({
    required this.instructor,
    required this.onTap,
  });

  final Trainer instructor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return SizedBox(
      width: 138,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.97,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CoachAvatar(
              avatar: instructor.avatar,
              initials: instructor.initials,
              size: 138,
            ),
            const SizedBox(height: 8),
            Text(
              instructor.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: brand.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              instructor.specialty,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: brand.textSecondary,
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
    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, _) => const SkeletonBox(width: 138, height: 138, radius: 8),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.brand});

  final BrandConfig brand;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Text(
        'Aún no hay profesores publicados',
        style: Theme.of(context).textTheme.bodySmall,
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
    return AppCard(
      child: Column(
        children: [
          Text(
            'No se pudieron cargar los profesores',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
