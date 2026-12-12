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

class AlliesScreen extends ConsumerWidget {
  const AlliesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    /// El directorio muestra TODOS los anuncios activos: primero los
    /// del carrusel (fijados — es lo que pagaron) y el resto en orden
    /// aleatorio para que no haya favoritismo.
    final sorted = ref.watch(alliesAdsProvider);

    return Stack(
      children: [
        const AmbientTopGlow(),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
          children: [
            Text('Patrocinadores', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Las marcas que apoyan tu entrenamiento',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            PressableScale(
              onTap: () => _AdSpacesSheet.show(context),
              child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: brand.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: brand.accent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: brand.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: brand.accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(
                    Icons.campaign_outlined,
                    size: 20,
                    color: brand.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anuncia tu marca aquí',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: brand.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Anuncia tu marca en línea · Ver planes y disponibilidad',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: brand.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: brand.accent,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'NUESTROS ALIADOS',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            letterSpacing: 1.4,
            color: brand.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        if (sorted.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: brand.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: brand.cardBorder),
            ),
            child: Text(
              'Aún no hay aliados activos',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          )
        else
          for (var i = 0; i < sorted.length; i++) ...[
            _AllyCard(ad: sorted[i])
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
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ad.placement != 'list'
                ? brand.accent.withValues(alpha: 0.38)
                : brand.cardBorder,
          ),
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
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: brand.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
