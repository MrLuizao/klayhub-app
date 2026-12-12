import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const bool useFirebase = true;

  /// Firebase disponible de verdad (inicializado en runtime).
  /// En tests o si el bootstrap falló, la app corre en modo demo/mock.
  static bool get firebaseActive => useFirebase && Firebase.apps.isNotEmpty;

  /// URL del API B2B; sobreescribir con --dart-define=API_BASE_URL=...
  /// en un dispositivo físico o build publicado (usar HTTPS en producción).
  static const String _configuredApiBaseUrl =
      String.fromEnvironment('API_BASE_URL');
  static String get apiBaseUrl => _configuredApiBaseUrl.isNotEmpty
      ? _configuredApiBaseUrl
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:3000'
          : 'http://localhost:3000';

  /// Stripe publishable key (pk_test_... / pk_live_...) — la app cobra
  /// con Payment Sheet; vacío = checkout deshabilitado.
  static const String stripePublishableKey =
      'pk_test_51UJPcdIWbzJbgGWCNjP6HCELAjY6AZzOWUASX16aUCiZ4d9Rfjp5ErPBTc5L3plWSEZI6ROg2Deg4dXZisuT3bGK001ZXTE0R6';

  /// OAuth web del nuevo proyecto (google-services.json).
  static const String googleWebClientId =
      '788972475713-59bpbiuhhe132ksk96u9tai0r9f0kqe3.apps.googleusercontent.com';

  static const String demoUserId = 'demo-user-001';
  static const String qrSigningKey = 'klayclub-dev-key';
  static const Duration qrTokenTtl = Duration(seconds: 45);

  /// =========================================================================
  /// PARÁMETROS DE CARACTERÍSTICAS DE IA (CODE-LEVEL FEATURE FLAGS)
  /// =========================================================================

  /// Activa o desactiva el "Coach de Bolsillo" (chat interactivo con Gemini).
  /// - `false`: Mantiene el código intacto pero oculta la interfaz y botones.
  /// - `true`: Activa la experiencia del chat de asistencia personal.
  static const bool enableAiCoachChat = false;

  /// Activa o desactiva las recomendaciones de horario y aforo por IA en la
  /// tarjeta de resumen semanal.
  /// - `false`: Muestra únicamente la tarjeta de racha clásica y días Lun-Dom.
  /// - `true`: Muestra el bloque inteligente con sugerencia de horario y aforo.
  static const bool enableAiCoachInsights = true;
}
