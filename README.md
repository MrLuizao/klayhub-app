# klayhub-app

KLAY Club — member-facing app for sports clubs, built with Flutter, Riverpod,
Firebase (Auth, Firestore, FCM) and Stripe.

Multi-tenant template: each club deploys its own Firebase project and build
with its own branding (`lib/core/branding/brands.dart` — static per build).
Current vertical: padel court-slot reservations (`courts`/`bookings` via the
KLAY Hub API).

Fase B activa: elección de sede, aforo en vivo y pase QR desde una hora
antes de una reserva confirmada. Recepción valida el acceso en el B2B;
la app nunca escribe `bookings`, `checkins` ni el aforo.

Sibling repo: `klayhub-crm` — admin console + backend API (Nuxt 3).

See `AGENTS.md` for architecture rules, flows and conventions.

## Firebase móvil del nuevo club

Android e iOS están registrados como `com.klayclub.app` en el nuevo
proyecto. Sus archivos están en `android/app/google-services.json` y
`ios/Runner/GoogleService-Info.plist`, y `lib/firebase_options.dart`
coincide con las tres apps (web, Android, iOS). El plist está incluido
en el target Runner. Si cambian los registros, vuelve a ejecutar
`flutterfire configure` sobre ese proyecto.

OAuth de Google quedó incluido en el JSON Android y el plist iOS
descargados después de habilitar el proveedor y registrar las SHA de
debug. `AppConfig.googleWebClientId` y el URL scheme de iOS provienen
de esos archivos nuevos. Para publicar, registra también las SHA del
**certificado release**. En iOS la app usa Apple: confirma el proveedor
Apple del nuevo proyecto Firebase y el equipo de firma en Xcode.

## Antes de publicar

- Para un dispositivo físico o producción, pasar
  `--dart-define=API_BASE_URL=https://...` al build de Flutter.
  El emulador Android usa `10.0.2.2` y el simulador iOS `localhost` por defecto.
- Configurar Stripe en ambos proyectos y verificar el webhook de
  `payment_intent.succeeded`. La clave publicable actual es **de prueba**;
  las claves secretas y el secreto del webhook viven únicamente en el B2B.
- Configurar Firebase/App Check, las firmas Android y los cron del B2B
  según los pendientes de ambos `AGENTS.md`.
- **Aún no habilitar como preferencias reales** los switches de
  notificaciones: son estado en memoria y el B2B envía anuncios al topic
  `all_members`. Hay que separar el topic de marketing en el B2B y
  sincronizar el consentimiento antes de prometer un opt-out.
- Los cupones creados desde un patrocinador son códigos locales, no
  canjes validados por servidor. Firestore prohíbe que la app escriba
  `/users/{uid}/coupons`; falta un endpoint de emisión y validación en el
  B2B antes de considerarlos canjeables.
