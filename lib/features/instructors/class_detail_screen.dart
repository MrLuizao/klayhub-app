import 'package:flutter/material.dart';

import '../../core/branding/brand.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pressable_scale.dart';
import '../support/support_chat_screen.dart';

class ClassTierOption {
  const ClassTierOption({
    required this.title,
    required this.subtitle,
    required this.price,
    this.badge,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? badge;
}

class ClubClassProgram {
  const ClubClassProgram({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.imageAsset,
    required this.schedule,
    required this.description,
    required this.highlights,
    required this.options,
    this.footnote,
  });

  final String id;
  final String category; // 'grupal' | 'particular' | 'clinic'
  final String title;
  final String subtitle;
  final String tag;
  final String imageAsset;
  final String schedule;
  final String description;
  final List<String> highlights;
  final List<ClassTierOption> options;
  final String? footnote;
}

const clubClassPrograms = <ClubClassProgram>[
  ClubClassProgram(
    id: 'academia-grupal',
    category: 'grupal',
    title: 'Academia Grupal',
    subtitle: 'Planes mensuales de 4 a 25 clases',
    tag: 'DESDE \$1,000/MES',
    imageAsset: 'assets/courts/court-1.jpg',
    schedule: 'Lun a sáb · 7:00–11:00 y 16:00–20:00',
    description:
        'Entrenamiento grupal por nivel con metodología técnica y táctica de pádel.',
    highlights: [
      'Grupos reducidos por nivel de juego',
      'Corrección de golpes: drive, revés, bandeja y víbora',
      'Inscripción \$600 bonificable en tu segunda mensualidad',
    ],
    options: [
      ClassTierOption(
        title: 'Plan 4 clases',
        subtitle: '1 clase por semana · mensual',
        price: '\$1,000',
      ),
      ClassTierOption(
        title: 'Plan 8 clases',
        subtitle: '2 clases por semana · mensual',
        price: '\$1,600',
      ),
      ClassTierOption(
        title: 'Plan 12 clases',
        subtitle: '3 clases por semana · mensual',
        price: '\$2,000',
        badge: 'POPULAR',
      ),
      ClassTierOption(
        title: 'Plan 25 clases',
        subtitle: 'Entrenamiento intensivo · mensual',
        price: '\$3,500',
      ),
    ],
    footnote: 'Precios en MXN · Cupos limitados por horario.',
  ),
  ClubClassProgram(
    id: 'iniciacion-padel',
    category: 'grupal',
    title: 'Iniciación Pádel',
    subtitle: 'Fundamentos, saque y reglamento',
    tag: 'DESDE \$1,000/MES',
    imageAsset: 'assets/courts/court-2.jpg',
    schedule: 'Lun a sáb · Mañana y tarde',
    description:
        'Ideal si estás empezando en el pádel: agarre de pala, rebote en cristal y colocación en cancha.',
    highlights: [
      'Aprende reglas, puntuación y posicionamiento básico',
      'Préstamo de pala incluido en tu primera semana',
      'Integración gradual a partidos amistosos del club',
    ],
    options: [
      ClassTierOption(
        title: 'Plan 4 clases',
        subtitle: '1 clase por semana · nivel inicial',
        price: '\$1,000',
      ),
      ClassTierOption(
        title: 'Plan 8 clases',
        subtitle: '2 clases por semana · nivel inicial',
        price: '\$1,600',
        badge: 'RECOMENDADO',
      ),
    ],
    footnote: 'Tarifas en MXN · Grupos de hasta 4 jugadores por cancha.',
  ),
  ClubClassProgram(
    id: 'particular-1a1',
    category: 'particular',
    title: 'Particular 1 a 1',
    subtitle: 'Sesión individual personalizada',
    tag: 'DESDE \$400/SESIÓN',
    imageAsset: 'assets/courts/court-3.jpg',
    schedule: 'Horario flexible según disponibilidad',
    description:
        'Entrena a tu ritmo con un profesor dedicado 100% a pulir tu técnica y lectura de partido.',
    highlights: [
      'Plan de trabajo hecho a la medida de tus objetivos',
      'Video análisis puntual de postura y golpeo',
      'Incluye pelotas y material de entrenamiento',
    ],
    options: [
      ClassTierOption(
        title: '1 sesión individual',
        subtitle: '60 minutos · 1 jugador',
        price: '\$400',
      ),
      ClassTierOption(
        title: 'Paquete 10 sesiones',
        subtitle: 'Ahorra \$500 vs sesión suelta',
        price: '\$3,500',
        badge: 'MEJOR VALOR',
      ),
    ],
    footnote: 'Tarifas en MXN · Reserva directa con el club.',
  ),
  ClubClassProgram(
    id: 'parejas-trios',
    category: 'particular',
    title: 'Parejas y Tríos',
    subtitle: 'Clases para 2 o 3 jugadores',
    tag: 'DESDE \$500/SESIÓN',
    imageAsset: 'assets/courts/court-1.jpg',
    schedule: 'Horario flexible según disponibilidad',
    description:
        'Sesiones privadas diseñadas para parejas de torneo o grupos de amigos que quieren coordinar su juego.',
    highlights: [
      'Sincronización en red, transiciones y comunicación',
      'Trabajo de globos defensivos y salidas de pared',
      'Paquetes de 10 sesiones disponibles',
    ],
    options: [
      ClassTierOption(
        title: '2 personas · 1 sesión',
        subtitle: 'Paquete 10 sesiones: \$4,000',
        price: '\$500',
        badge: 'PAREJAS',
      ),
      ClassTierOption(
        title: '3 personas · 1 sesión',
        subtitle: 'Paquete 10 sesiones: \$5,500',
        price: '\$700',
      ),
    ],
    footnote: 'Tarifas en MXN · Precio total por sesión.',
  ),
  ClubClassProgram(
    id: 'clinic-bandeja',
    category: 'clinic',
    title: 'Clinic Bandeja y Víbora',
    subtitle: 'Juego aéreo y definición en red',
    tag: 'CLINIC TÉCNICO',
    imageAsset: 'assets/courts/court-2.jpg',
    schedule: 'Sábados · 9:00 a 11:00',
    description:
        'Clínica intensiva enfocada en dominar la bandeja, la víbora y el remate por tres.',
    highlights: [
      'Repeticiones guiadas con carro de pelotas',
      'Ajuste de empuñadura y punto de impacto',
      'Situaciones reales de presión en la red',
    ],
    options: [
      ClassTierOption(
        title: 'Sesión de clinic',
        subtitle: '90 minutos · cupo limitado',
        price: '\$450',
      ),
    ],
    footnote: 'Incluye hidratación y pelotas de torneo.',
  ),
  ClubClassProgram(
    id: 'sparring-competitivo',
    category: 'clinic',
    title: 'Sparring Competitivo',
    subtitle: 'Estrategia y ritmo de torneo',
    tag: 'NIVEL INTERMEDIO / PRO',
    imageAsset: 'assets/courts/court-3.jpg',
    schedule: 'Martes y jueves · 18:00 a 20:00',
    description:
        'Partidos dirigidos con correcciones tácticas en vivo para elevar tu rendimiento en torneos.',
    highlights: [
      'Lectura de rivales y selección de tiros',
      'Manejo de puntos clave y tie-breaks',
      'Feedback directo del profesor al finalizar cada set',
    ],
    options: [
      ClassTierOption(
        title: 'Sesión sparring',
        subtitle: '90 minutos en cancha',
        price: '\$400',
      ),
    ],
    footnote: 'Cupo máximo 4 jugadores por sesión.',
  ),
];

/// Pantalla de detalle de clase / programa de la Academia Punto 30.
class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({super.key, required this.program});

  final ClubClassProgram program;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  int _selectedOption = 0;

  @override
  void initState() {
    super.initState();
    final popular = widget.program.options.indexWhere((o) => o.badge != null);
    if (popular >= 0) _selectedOption = popular;
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final program = widget.program;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        backgroundColor: brand.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          program.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(23),
                  ),
                  child: SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(program.imageAsset, fit: BoxFit.cover),
                        ColoredBox(color: Colors.black.withValues(alpha: 0.3)),
                        Positioned(
                          left: 14,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              program.tag,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                                color: brand.accent,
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
                      Text(
                        program.subtitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: brand.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: brand.accent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              program.schedule,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: brand.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        program.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: brand.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Elige tu plan o modalidad',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < program.options.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _OptionTile(
              option: program.options[i],
              selected: i == _selectedOption,
              onTap: () {
                AppHaptics.selection();
                setState(() => _selectedOption = i);
              },
            ),
          ],
          const SizedBox(height: 22),
          Text(
            '¿Qué incluye?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < program.highlights.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: brand.accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          program.highlights[i],
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: brand.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (program.footnote != null) ...[
            const SizedBox(height: 12),
            Text(
              program.footnote!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: brand.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 22),
          PressableScale(
            onTap: () {
              AppHaptics.medium();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SupportChatScreen(),
                ),
              );
            },
            child: Container(
              height: 50,
              width: double.infinity,
              decoration: BoxDecoration(
                color: brand.accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  'Solicitar inscripción',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: brand.background,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ClassTierOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: brand.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? brand.accent : brand.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          option.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: brand.textPrimary,
                          ),
                        ),
                      ),
                      if (option.badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: brand.accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            option.badge!,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: brand.accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: brand.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              option.price,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: selected ? brand.accent : brand.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
