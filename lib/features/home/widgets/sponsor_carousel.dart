import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/cover_image.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../data/models/sponsor_ad.dart';
import '../../metrics/ad_metrics_provider.dart';

class SponsorCarousel extends ConsumerStatefulWidget {
  const SponsorCarousel({super.key, required this.ads});

  final List<SponsorAd> ads;

  @override
  ConsumerState<SponsorCarousel> createState() => _SponsorCarouselState();
}

class _SponsorCarouselState extends ConsumerState<SponsorCarousel> {
  late final PageController _controller = PageController(
    viewportFraction: 0.92,
  );
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.ads.isNotEmpty) {
        ref
            .read(adMetricsProvider.notifier)
            .track(widget.ads.first.id, 'impression');
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients || widget.ads.length < 2) {
        return;
      }
      final next = (_controller.page!.round() + 1) % widget.ads.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _openAd(SponsorAd ad) {
    AppHaptics.medium();
    ref.read(adMetricsProvider.notifier).track(ad.id, 'tap');
    Navigator.of(context).pushNamed('/sponsor', arguments: ad);
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    if (widget.ads.isEmpty) return const SizedBox.shrink();

    final safeIndex = _page.clamp(0, widget.ads.length - 1);

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _controller,
            clipBehavior: Clip.none,
            itemCount: widget.ads.length,
            onPageChanged: (page) {
              setState(() => _page = page);
              if (page >= 0 && page < widget.ads.length) {
                ref
                    .read(adMetricsProvider.notifier)
                    .track(widget.ads[page].id, 'impression');
              }
            },
            itemBuilder: (context, index) {
              final ad = widget.ads[index];
              final isCurrent = index == safeIndex;

              return AnimatedScale(
                scale: isCurrent ? 1.0 : 0.96,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: PressableScale(
                    pressedScale: 0.975,
                    onTap: () => _openAd(ad),
                    child: Container(
                      decoration: BoxDecoration(
                        color: brand.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: brand.cardBorder),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CoverImage(
                              url: ad.imageUrl,
                              icon: Icons.storefront_rounded,
                            ),
                            ColoredBox(
                              color: Colors.black.withValues(alpha: 0.28),
                            ),
                            Positioned(
                              top: 12,
                              left: 12,
                              right: 12,
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: brand.background.withValues(
                                          alpha: 0.82,
                                        ),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        ad.advertiser.toUpperCase(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.9,
                                          color: brand.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (ad.badge.trim().isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: brand.accent,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        ad.badge.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.6,
                                          color: brand.readableOn(brand.accent),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: _AllyStrip(ad: ad),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.ads.length; i++)
              GestureDetector(
                onTap: () {
                  AppHaptics.selection();
                  _controller.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: i == safeIndex ? 20 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: i == safeIndex ? brand.accent : brand.cardBorder,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AllyStrip extends StatelessWidget {
  const _AllyStrip({required this.ad});

  final SponsorAd ad;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final cta = ad.ctaLabel.trim().isNotEmpty
        ? ad.ctaLabel.trim()
        : 'Ver beneficio';

    return Container(
      decoration: BoxDecoration(
        color: brand.surface,
        border: Border(
          top: BorderSide(color: brand.cardBorder, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 11, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ad.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.2,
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
                    fontWeight: FontWeight.w500,
                    color: brand.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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
              color: brand.accent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              cta,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.2,
                color: brand.readableOn(brand.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
