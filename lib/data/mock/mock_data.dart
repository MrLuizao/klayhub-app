import 'package:flutter/material.dart';

import '../models/branch.dart';
import '../models/coupon.dart';
import '../models/member.dart';
import '../models/promo.dart';
import '../models/reward.dart';
import '../models/sponsor_ad.dart';
import '../models/store_product.dart';
import '../models/trainer.dart';

/// Sede única del club (fase A) — id `default`, igual que el
/// `branch_id` que el B2B asigna a las canchas y bookings.
const mockBranches = <Branch>[
  Branch(
    id: 'default',
    brandId: 'klay_club',
    name: 'Punto 30 · Metepec',
    maxCapacity: 120,
    currentCapacity: 0,
    status: 'OPEN',
    address: 'Entre Condado del Valle y Dreams Lagoons Foresta, Metepec',
    openMinutes: 7 * 60,
    closeMinutes: 23 * 60,
    lat: 19.2926,
    lng: -99.6572,
    imageUrl: 'https://images.unsplash.com/photo-1554068865-24cecd4e34b8?w=800&h=500&fit=crop&auto=format',
  ),
];

const mockMember = Member(
  id: 'demo-user-001',
  name: 'Luis Rojas',
  photoUrl: 'https://picsum.photos/seed/cf-member/300/400',
  membershipStatus: 'ACTIVE',
  memberNumber: 'CF-00421',
  planId: 'black',
  membershipUntil: null,
  weeklyGoal: 4,
  points: 60,
);

final mockTrainers = <Trainer>[
  Trainer(
    id: 't1',
    branchId: 'select',
    name: 'Marcos Villalba',
    specialty: 'Fuerza · Hipertrofia',
    shift: 'MAÑANA',
    avatar: 'bronce',
  ),
  Trainer(
    id: 't2',
    branchId: 'select',
    name: 'Lucía Ortega',
    specialty: 'Movilidad · Yoga',
    shift: 'MAÑANA',
    avatar: 'rosa',
  ),
  Trainer(
    id: 't3',
    branchId: 'select',
    name: 'Diego Salas',
    specialty: 'Cross Training',
    shift: 'TARDE',
    avatar: 'ember',
  ),
  Trainer(
    id: 't4',
    branchId: 'select',
    name: 'Carla Mendoza',
    specialty: 'Pérdida de grasa',
    shift: 'TARDE',
    avatar: 'terra',
  ),
  Trainer(
    id: 't5',
    branchId: 'select',
    name: 'Iván Paredes',
    specialty: 'Boxeo · Acondicionamiento',
    shift: 'NOCHE',
    avatar: 'vine',
  ),
];

final mockPromos = <Promo>[
  Promo(
    id: 'p1',
    title: 'Whey X-Treme 2 lb',
    subtitle: '25% OFF en toda la línea de suplementos',
    badge: '-25%',
    imageUrl: 'https://picsum.photos/seed/cf-promo1/700/400',
  ),
  Promo(
    id: 'p2',
    title: 'Nueva Colección CF',
    subtitle: 'Merchandising exclusivo para socios',
    badge: 'NUEVO',
    imageUrl: 'https://picsum.photos/seed/cf-promo2/700/400',
  ),
  Promo(
    id: 'p3',
    title: 'Hidrátate 2x1',
    subtitle: 'Bebidas de recepción todo el mes',
    badge: '2x1',
    imageUrl: 'https://picsum.photos/seed/cf-promo3/700/400',
  ),
];

final mockSponsorAds = <SponsorAd>[
  SponsorAd(
    id: 'ad1',
    advertiser: 'NutriShop',
    brandColor: 0xFFF97316,
    title: 'Whey X-Treme -20%',
    subtitle: 'Solo con tu credencial de socio',
    imageUrl: 'https://picsum.photos/seed/ad-nutri/700/400',
    ctaLabel: 'Ver oferta',
    description:
        'Tienda de suplementos deportivos. Muestra tu credencial de socio y obtén 20% de descuento en proteínas, creatina y pre-entrenos.',
    address: 'Av. Tecnológico 1200, Plaza San Carlos, Metepec',
    lat: 19.2547,
    lng: -99.6285,
    phone: '+52 722 555 0101',
    socials: const SponsorAdSocials(
      instagram: 'https://instagram.com/nutrishop.metepec',
      facebook: 'https://facebook.com/nutrishopmx',
      website: 'https://nutrishop.mx',
      whatsapp: '+52 722 555 0101',
    ),
    photos: const [
      'https://picsum.photos/seed/ad-nutri-1/600/400',
      'https://picsum.photos/seed/ad-nutri-2/600/400',
      'https://picsum.photos/seed/ad-nutri-3/600/400',
    ],
  ),
  SponsorAd(
    id: 'ad2',
    advertiser: 'SportLine',
    brandColor: 0xFFEF4444,
    title: 'Guantes y straps -15%',
    subtitle: 'En sucursal Plaza o online',
    imageUrl: 'https://picsum.photos/seed/ad-sport/700/400',
    ctaLabel: 'Comprar',
    branchId: 'select',
    description:
        'Tienda de artículos deportivos. Descuento en guantes, straps, cinturones y accesorios de entrenamiento para socios.',
    address: 'Plaza Metepec, Local 214, Metepec',
    lat: 19.2598,
    lng: -99.6012,
    phone: '+52 722 555 0202',
    socials: const SponsorAdSocials(
      instagram: 'https://instagram.com/sportline.mx',
      facebook: 'https://facebook.com/sportlinemx',
      tiktok: 'https://tiktok.com/@sportlinemx',
      website: 'https://sportline.mx',
    ),
    photos: const [
      'https://picsum.photos/seed/ad-sport-1/600/400',
      'https://picsum.photos/seed/ad-sport-2/600/400',
    ],
  ),
  SponsorAd(
    id: 'ad3',
    advertiser: 'Café Verde',
    brandColor: 0xFF22C55E,
    title: 'Cold brew 2x1 post-entreno',
    subtitle: 'A dos cuadras de sede Centro',
    imageUrl: 'https://picsum.photos/seed/ad-cafe/700/400',
    ctaLabel: 'Cómo llegar',
    branchId: 'centro',
    description:
        'Cafetería de especialidad con opciones saludables: cold brew, bowls y snacks post-entreno. 2x1 para socios de lunes a viernes.',
    address: 'Calle Juárez 45, Centro, Metepec',
    lat: 19.2511,
    lng: -99.6049,
    phone: '+52 722 555 0303',
    socials: const SponsorAdSocials(
      instagram: 'https://instagram.com/cafeverde.mtp',
      whatsapp: '+52 722 555 0303',
    ),
    photos: const ['https://picsum.photos/seed/ad-cafe-1/600/400'],
    placement: 'list',
  ),
];

final mockProducts = <StoreProduct>[
  StoreProduct(
    id: 's1',
    name: 'Whey Protein X-Treme',
    category: 'Suplementos',
    price: 520,
    oldPrice: 650,
    tag: '-20%',
    imageUrl: 'https://picsum.photos/seed/cf-whey/400/300',
  ),
  StoreProduct(
    id: 's2',
    name: 'Creatina 300g',
    category: 'Suplementos',
    price: 240,
    imageUrl: 'https://picsum.photos/seed/cf-creatine/400/400',
  ),
  StoreProduct(
    id: 'sp3',
    name: 'Pre-Entreno Blast',
    category: 'Suplementos',
    price: 310,
    oldPrice: 380,
    tag: 'OFERTA',
    imageUrl: 'https://picsum.photos/seed/cf-preworkout/400/400',
  ),
  StoreProduct(
    id: 'sp4',
    name: 'Camiseta Dry-Fit CF',
    category: 'Merchandising',
    price: 149,
    tag: 'NUEVO',
    imageUrl: 'https://picsum.photos/seed/cf-shirt/400/400',
  ),
  StoreProduct(
    id: 'sp5',
    name: 'Shaker CF 700ml',
    category: 'Merchandising',
    price: 89,
    imageUrl: 'https://picsum.photos/seed/cf-shaker/400/400',
  ),
  StoreProduct(
    id: 'sp6',
    name: 'Gorra Snapback',
    category: 'Merchandising',
    price: 95,
    imageUrl: 'https://picsum.photos/seed/cf-cap/400/400',
  ),
  StoreProduct(
    id: 'sp7',
    name: 'Energizante X-Treme',
    category: 'Bebidas',
    price: 15,
    tag: '2x1',
    imageUrl: 'https://picsum.photos/seed/cf-drink/400/400',
  ),
  StoreProduct(
    id: 'sp8',
    name: 'Barrita Proteica',
    category: 'Suplementos',
    price: 18,
    imageUrl: 'https://picsum.photos/seed/cf-bar/400/400',
  ),
  StoreProduct(
    id: 's9',
    name: 'Guantes Training',
    category: 'Merchandising',
    price: 140,
    oldPrice: 180,
    tag: '-22%',
    imageUrl: 'https://picsum.photos/seed/cf-gloves/400/400',
  ),
  StoreProduct(
    id: 's10',
    name: 'Agua Mineral 600ml',
    category: 'Bebidas',
    price: 8,
    imageUrl: 'https://picsum.photos/seed/cf-water/400/400',
  ),
];

final mockCoupons = <Coupon>[
  Coupon(
    id: 'c1',
    brandId: 'klay_club',
    title: 'Proteína X-Treme -25%',
    description: 'En suplementos de recepción · 2kg',
    badge: '-25%',
    code: 'CF-PRO25',
    planIds: <String>['plus', 'black'],
    expiresAt: DateTime.now().add(const Duration(days: 7)),
  ),
  Coupon(
    id: 'c2',
    brandId: 'klay_club',
    title: 'Invita a un amigo',
    description: 'Clase grupal gratis para un acompañante',
    badge: '1 FREE',
    code: 'CF-GUEST1',
    planIds: <String>['black'],
    expiresAt: DateTime.now().add(const Duration(days: 14)),
  ),
  Coupon(
    id: 'c3',
    brandId: 'klay_club',
    title: 'Bebidas 2x1',
    description: 'Bebidas de recepción después de las 18:00',
    badge: '2x1',
    code: 'CF-BEB2X1',
    planIds: <String>['classic', 'plus'],
    expiresAt: DateTime.now().add(const Duration(days: 30)),
  ),
  Coupon(
    id: 'c4',
    brandId: 'klay_club',
    title: 'Merch Punto 30 -15%',
    description: 'Camisetas, guantes y accesorios',
    badge: '-15%',
    code: 'CF-MERCH15',
    planIds: <String>['classic'],
    expiresAt: DateTime.now().add(const Duration(days: 21)),
  ),
];

final mockRewards = <Reward>[
  const Reward(
    id: 'smoothie',
    name: 'Smoothie gratis',
    description: 'Un smoothie del bar al terminar tu entrenamiento',
    pointsCost: 50,
    icon: 'cup',
    active: true,
  ),
  const Reward(
    id: 'guest-pass',
    name: 'Pase de invitado',
    description: 'Un día gratis para un acompañante',
    pointsCost: 100,
    icon: 'users',
    active: true,
  ),
  const Reward(
    id: 'pt-session',
    name: 'Sesión con entrenador',
    description: '30 minutos de sesión personalizada',
    pointsCost: 200,
    icon: 'dumbbell',
    active: true,
  ),
  const Reward(
    id: 'week-free',
    name: 'Semana gratis',
    description: '7 días de extensión en tu membresía',
    pointsCost: 350,
    icon: 'calendar',
    active: true,
  ),
];

/// Visitas demo — esta semana lun/mié + la semana pasada completa.
Set<String> mockVisitDates() {
  final now = DateTime.now();
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return {
    key(monday),
    key(monday.add(const Duration(days: 2))),
    key(monday.subtract(const Duration(days: 1))),
    key(monday.subtract(const Duration(days: 3))),
    key(monday.subtract(const Duration(days: 5))),
  };
}

final mockNotices = <(IconData, String, String, String)>[
  (
    Icons.campaign_rounded,
    'Spin Night este viernes',
    'Reserva tu bici antes de las 18:00, cupos limitados.',
    'Hace 2 h',
  ),
  (
    Icons.local_fire_department_rounded,
    'Reto Punto 30 días',
    'Suma 12 entrenamientos y gana merchandising exclusivo.',
    'Ayer',
  ),
  (
    Icons.verified_rounded,
    'Membresía al día',
    'Tu renovación automática está programada para el 30/09.',
    'Ayer',
  ),
];
