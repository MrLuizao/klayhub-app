import 'package:flutter/material.dart';

import 'brand.dart';

const klayClub = BrandConfig(
  id: 'klay_club',
  appName: 'PUNTO 30',
  tagline: 'Pádel Club · Metepec',
  background: Color(0xFF080C23),
  surface: Color(0xFF111737),
  cardBorder: Color(0xFF232C5C),
  accent: Color(0xFFB1D600),
  accentDark: Color(0xFF1E22AA),
  textPrimary: Color(0xFFFFFFFF),
  textSecondary: Color(0xFFB8C0E0),
);

const novaFit = BrandConfig(
  id: 'nova_fit',
  appName: 'NOVA FIT',
  tagline: 'Tu mejor versión',
  background: Color(0xFF0B1014),
  surface: Color(0xFF121A20),
  cardBorder: Color(0xFF22303A),
  accent: Color(0xFF22D3EE),
  accentDark: Color(0xFF0E7490),
  textPrimary: Color(0xFFFFFFFF),
  textSecondary: Color(0xFF8CA3B5),
);

const availableBrands = <BrandConfig>[klayClub, novaFit];
