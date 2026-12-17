import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/branding/brand.dart';
import '../../core/config/app_config.dart';
import '../../core/firebase/api_client.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/ambient_glow.dart';
import '../../core/widgets/badge_chip.dart';
import '../../core/widgets/cover_image.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../data/models/sponsor_ad.dart';
import '../home/providers/sponsor_ads_provider.dart';
import '../metrics/ad_metrics_provider.dart';
import '../promotions/providers/promotions_providers.dart';
import '../promotions/widgets/coupon_card.dart';
import '../promotions/widgets/coupon_qr_sheet.dart';

/// Espacio publicitario vendible — rate card estático.
/// Los precios varían por ubicación: el carrusel del Home es el
/// premium, el directorio de esta sección es la entrada básica.
class _AdSpace {
  const _AdSpace({
    required this.icon,
    required this.name,
    required this.price,
    required this.period,
    required this.description,
    this.badge,
  });

  final IconData icon;
  final String name;
  final String price;
  final String period;
  final String description;
  final String? badge;
}

const _adSpaces = [
  _AdSpace(
    icon: Icons.view_carousel_outlined,
    name: 'Carrusel principal',
    price: r'$1,490',
    period: '/mes',
    description:
        'Tu anuncio rota en el Home de todos los socios con imagen, '
        'badge y botón de acción. Es la ubicación con más alcance.',
    badge: 'MAYOR ALCANCE',
  ),
  _AdSpace(
    icon: Icons.notifications_active_outlined,
    name: 'Push patrocinada',
    price: r'$990',
    period: '/envío',
    description:
        'Notificación directa al celular de los socios con tu oferta. '
        'Se agenda desde la consola con segmentación por sede.',
  ),
  _AdSpace(
    icon: Icons.storefront_outlined,
    name: 'Directorio de Aliados',
    price: r'$490',
    period: '/mes',
    description:
        'Tu ficha completa en esta sección: descripción, fotos, '
        'ubicación y redes. Presencia permanente sin rotación.',
    badge: 'BÁSICO',
  ),
];

class AlliesScreen extends ConsumerStatefulWidget {
  const AlliesScreen({super.key});

  @override
  ConsumerState<AlliesScreen> createState() => _AlliesScreenState();
}

class _AlliesScreenState extends ConsumerState<AlliesScreen> {
  static const _filters = [
    ('all', 'Todos'),
    ('alimentos', 'Alimentos'),
    ('deporte', 'Deporte'),
    ('bienestar', 'Bienestar'),
    ('servicios', 'Servicios'),
  ];

  String _filter = 'all';
  bool _isGrid = false;

  bool _matchesFilter(SponsorAd ad, String filter) {
    if (filter == 'all') return true;
    final text =
        '${ad.advertiser} ${ad.title} ${ad.subtitle} ${ad.description}'
            .toLowerCase();
    return switch (filter) {
      'alimentos' =>
        text.contains('café') ||
            text.contains('cafe') ||
            text.contains('bebida') ||
            text.contains('smoothie') ||
            text.contains('bowl') ||
            text.contains('green lab'),
      'deporte' =>
        text.contains('pádel') ||
            text.contains('padel') ||
            text.contains('pala') ||
            text.contains('pelota') ||
            text.contains('shop'),
      'bienestar' =>
        text.contains('fisio') ||
            text.contains('muscular') ||
            text.contains('nutri') ||
            text.contains('recuperación') ||
            text.contains('salud'),
      'servicios' =>
        text.contains('barber') ||
            text.contains('lavado') ||
            text.contains('wash') ||
            text.contains('auto') ||
            text.contains('corte'),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    /// El directorio muestra TODOS los anuncios activos: primero los
    /// del carrusel (fijados — es lo que pagaron) y el resto en orden
    /// aleatorio para que no haya favoritismo.
    final sorted = ref.watch(alliesAdsProvider);
    final filtered = sorted
        .where((ad) => _matchesFilter(ad, _filter))
        .toList();
    final generated = ref.watch(generatedCouponsProvider).values.toList();

    return Stack(
      children: [
        const AmbientTopGlow(),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
            Text('Aliados', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Marcas del club, beneficios y promociones',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            PressableScale(
              onTap: () => _AdSpacesSheet.show(context),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: brand.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: brand.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Anuncia tu marca aquí',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: brand.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Planes y espacios disponibles en el club',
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
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: brand.accent,
                      ),
                      child: Icon(
                        Icons.campaign_rounded,
                        size: 19,
                        color: brand.background,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'NUESTROS ALIADOS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.4,
                  color: brand.textSecondary,
                ),
              ),
            ),
            PressableScale(
              pressedScale: 0.92,
              onTap: () {
                AppHaptics.selection();
                setState(() => _isGrid = !_isGrid);
              },
              child: Tooltip(
                message: _isGrid ? 'Vista en lista' : 'Vista en cuadrícula',
                child: Container(
                  width: 34,
                  height: 34,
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
        const SizedBox(height: 10),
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
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          const _EmptySectionCard(
            icon: Icons.storefront_outlined,
            title: 'Sin aliados en esta categoría',
            subtitle: 'Prueba seleccionando otro filtro arriba.',
          )
        else if (_isGrid)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.86,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, i) => _AllyGridCard(ad: filtered[i])
                .animate(delay: Duration(milliseconds: 40 + i * 50))
                .fadeIn(duration: const Duration(milliseconds: 300)),
          )
        else
          for (var i = 0; i < filtered.length; i++) ...[
            _AllyCard(ad: filtered[i])
                .animate(delay: Duration(milliseconds: 50 + i * 65))
                .fadeIn(duration: const Duration(milliseconds: 340))
                .slideY(
                  begin: 0.05,
                  end: 0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 24),
        Text(
          'Cupones',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (generated.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _EmptySectionCard(
              icon: Icons.confirmation_number_outlined,
              title: 'Sin cupones de aliados aún',
              subtitle:
                  'Elige un aliado arriba y presiona "Obtener cupón" para activarlo.',
            ),
          ),
        for (var i = 0; i < generated.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CouponCard(
              coupon: generated[i],
              onTap: () => CouponQrSheet.show(context, generated[i]),
            ),
          )
          ],
        ),
      ],
    );
  }
}

/// Rate card de espacios publicitarios conectado a `/api/ads/self-serve`
/// con redirección directa al portal `/anuncia`.
class _AdSpacesSheet extends StatefulWidget {
  const _AdSpacesSheet();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AdSpacesSheet(),
    );
  }

  @override
  State<_AdSpacesSheet> createState() => _AdSpacesSheetState();
}

class _AdSpacesSheetState extends State<_AdSpacesSheet> {
  List<_AdSpace> _spaces = _adSpaces;
  String? _availabilityNote;
  bool _loading = AppConfig.firebaseActive;

  @override
  void initState() {
    super.initState();
    if (_loading) _loadSelfServe();
  }

  Future<void> _loadSelfServe() async {
    try {
      final res = await ApiClient.get('/api/ads/self-serve');
      final slots = res['slots'] as Map<String, dynamic>?;
      final carousel = slots?['carousel'] as Map<String, dynamic>?;
      final list = slots?['list'] as Map<String, dynamic>?;
      final push = res['push'] as Map<String, dynamic>?;
      final occ = res['carousel'] as Map<String, dynamic>?;

      final dynamicSpaces = <_AdSpace>[];
      if (carousel == null || carousel['enabled'] != false) {
        final price = (carousel?['pricePerWeek'] as num?)?.toInt() ?? 490;
        final totalSlots = (occ?['slots'] as num?)?.toInt() ?? 5;
        final occupied = (occ?['occupied'] as num?)?.toInt() ?? 0;
        final free = (totalSlots - occupied).clamp(0, totalSlots);
        dynamicSpaces.add(
          _AdSpace(
            icon: Icons.view_carousel_outlined,
            name: 'Carrusel principal',
            price: '\$$price',
            period: ' MXN/sem',
            description:
                'Tu anuncio rota en el Home de todos los socios con imagen, '
                'badge y botón de acción. Incluye 1 push gratis al aprobarse.',
            badge: free > 0 ? '$free/$totalSlots LIBRES' : 'MAYOR ALCANCE',
          ),
        );
        if (free == 0) {
          _availabilityNote =
              'Los $totalSlots lugares del carrusel están ocupados ahora; '
              'puedes apartar tu lugar en línea y se activa en cuanto se libere.';
        }
      }

      if (list == null || list['enabled'] != false) {
        final price = (list?['pricePerWeek'] as num?)?.toInt() ?? 190;
        dynamicSpaces.add(
          _AdSpace(
            icon: Icons.storefront_outlined,
            name: 'Directorio de Aliados',
            price: '\$$price',
            period: ' MXN/sem',
            description:
                'Tu ficha completa en esta sección: descripción, fotos, '
                'ubicación y redes. Incluye 1 push gratis al aprobarse.',
            badge: 'BÁSICO',
          ),
        );
      }

      if (push != null &&
          push['enabled'] == true &&
          ((push['count'] as num?)?.toInt() ?? 0) > 0) {
        final count = (push['count'] as num).toInt();
        final price = (push['price'] as num?)?.toInt() ?? 0;
        dynamicSpaces.add(
          _AdSpace(
            icon: Icons.notifications_active_outlined,
            name: 'Paquete de $count pushes extra',
            price: '\$$price',
            period: ' MXN',
            description:
                'Complemento opcional: envía $count notificaciones adicionales '
                '(1 por semana) directo al celular de los socios.',
          ),
        );
      }

      if (mounted && dynamicSpaces.isNotEmpty) {
        setState(() {
          _spaces = dynamicSpaces;
          _loading = false;
        });
      } else if (mounted) {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPortal() async {
    AppHaptics.medium();
    final uri = Uri.parse('${AppConfig.apiBaseUrl}/anuncia');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: brand.cardBorder),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: SingleChildScrollView(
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
            Text(
              'Espacios publicitarios',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: brand.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Contrata tu espacio en línea en minutos. El carrusel del Home es el '
              'espacio con mayor visibilidad.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.45,
                color: brand.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(color: brand.accent),
                ),
              )
            else
              for (final space in _spaces) ...[
                _AdSpaceCard(space: space),
                const SizedBox(height: 10),
              ],
            if (_availabilityNote != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: brand.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: brand.cardBorder),
                ),
                child: Text(
                  _availabilityNote!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: brand.textSecondary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            PressableScale(
              enableHaptic: false,
              onTap: _openPortal,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: brand.accent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.campaign_rounded,
                      size: 18,
                      color: brand.readableOn(brand.accent),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Anunciar mi marca en línea',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: brand.readableOn(brand.accent),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.open_in_new_rounded,
                      size: 15,
                      color: brand.readableOn(brand.accent),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdSpaceCard extends StatelessWidget {
  const _AdSpaceCard({required this.space});

  final _AdSpace space;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final highlight = space.badge == 'MAYOR ALCANCE';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brand.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight ? brand.accent.withValues(alpha: 0.55) : brand.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: brand.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: brand.accent.withValues(alpha: 0.4)),
            ),
            child: Icon(space.icon, size: 20, color: brand.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        space.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: brand.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      space.price,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: brand.accent,
                      ),
                    ),
                    Text(
                      space.period,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: brand.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (space.badge != null) ...[
                  const SizedBox(height: 6),
                  BadgeChip(label: space.badge!, color: brand.accent),
                ],
                const SizedBox(height: 6),
                Text(
                  space.description,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: brand.textSecondary,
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

class _AllyCard extends ConsumerWidget {
  const _AllyCard({required this.ad});

  final SponsorAd ad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    return PressableScale(
      enableHaptic: true,
      onTap: () {
        ref.read(adMetricsProvider.notifier).track(ad.id, 'tap');
        Navigator.of(context).pushNamed('/sponsor', arguments: ad);
      },
      pressedScale: 0.975,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: brand.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: brand.cardBorder),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 56,
                height: 56,
                child: CoverImage(
                  url: ad.imageUrl,
                  icon: Icons.storefront_outlined,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          ad.advertiser.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: brand.accent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (ad.placement != 'list') ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.star_rounded,
                          size: 12,
                          color: brand.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    ad.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: brand.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ad.subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: brand.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _AllyGridCard extends ConsumerWidget {
  const _AllyGridCard({required this.ad});

  final SponsorAd ad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    return PressableScale(
      enableHaptic: true,
      onTap: () {
        ref.read(adMetricsProvider.notifier).track(ad.id, 'tap');
        Navigator.of(context).pushNamed('/sponsor', arguments: ad);
      },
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
                height: 100,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverImage(
                      url: ad.imageUrl,
                      icon: Icons.storefront_outlined,
                    ),
                    if (ad.badge.trim().isNotEmpty)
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
                            ad.badge.toUpperCase(),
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
                        ad.advertiser.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          color: brand.accent,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ad.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: brand.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Expanded(
                        child: Text(
                          ad.subtitle,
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

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: brand.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: brand.accent.withValues(alpha: 0.14),
            ),
            child: Icon(icon, size: 20, color: brand.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                    color: brand.textSecondary,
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
