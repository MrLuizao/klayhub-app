# KLAY CLUB — App del cliente (Flutter)

Flutter + Riverpod + Firebase (Auth, Firestore, FCM) + Stripe.
Es la app del cliente del club deportivo — **nunca escribe colecciones críticas**
(`bookings`, `checkins`, `courts`, `branches.current_capacity`); todo
cambio pasa por el API del B2B vía `ApiClient` (Bearer ID token).

**Multi-tenant**: este repo es el template/base; cada club se despliega
con su propio proyecto Firebase + build con su branding
(`lib/core/branding/brands.dart` — estático por build).

Repo hermano — consola de administración + backend API (Nuxt 3):
`klayhub-crm` — **ver su `AGENTS.md` y
`FIRESTORE.md` para modelo de datos, endpoints y matriz de roles.**

## ⚡ Regla de Oro de Agilidad y Pruebas

- **NO ejecutar pruebas unitarias (`flutter test`, etc.) de forma automática**: Las pruebas solo se realizan **cuando el usuario lo indique expresamente**. No correr suites de prueba ni comandos largos por iniciativa propia.
- **Flujo de trabajo ágil y directo**: Resolver solicitudes con modificaciones concisas, precisas y directas al código. Evitar diagnósticos redundantes, pasos intermedios innecesarios o procesos largos.
- **Validación ligera de sintaxis**: La única verificación tras cambios de código es confirmar que no existan errores de compilación (`flutter analyze`), manteniéndolo ágil y sin bloquear al usuario con esperas innecesarias.

## Comandos

```bash
flutter analyze   # verificación rápida de sintaxis (debe quedar en 0 issues)
flutter run       # ejecutar la app en emulador o dispositivo
```

## Configuración

- `lib/core/config/app_config.dart`: `apiBaseUrl` apunta a
  `http://localhost:3000` en dev (prod: dominio Vercel del B2B).
  `firebaseActive` = `useFirebase && Firebase.apps.isNotEmpty` — sin
  Firebase la app corre en modo demo en memoria.
- `firebase_options.dart` + `google-services.json` (Android) configurados.

## Estructura

- `lib/core/` — branding **estático por build** (`brands.dart` +
  `activeBrandProvider` → un `BrandConfig` fijo; NO se fetcha
  `/config/brand` en runtime — cada tenant compila su propio build),
  config,
  firebase (`api_client`, `auth_provider`, `push_notification_service`,
  `app_bootstrap`), theme, widgets compartidos
- `lib/data/` — models (Firestore snake_case ↔ Dart), repositories
  (queries de solo lectura a Firestore), mock (fallback demo)
- `lib/features/` — por pantalla: `home`, `court_reservations` (canchas +
  agenda de slots + pago), `instructors`, `sponsors` (aliados/patrocinadores),
  `promotions`, `rewards`, `profile`, `checkin` (activo), `payments` (legado),
  `auth`, `onboarding`, `metrics`, `sponsor_detail`, `support`, `shell`
- Bottom nav (`shell/main_shell.dart`): 0 Inicio · 1 Reservar · 2 Instructores
  · 3 Patrocinadores — son **4 tabs**. El Perfil NO es tab; se abre tocando
  el avatar del header del Home (push → `profile_screen` como modal).
  Promociones y Recompensas se abren como pantallas empujadas (desde
  Perfil → Cuenta, o por push `target: 'promos'` / `type: 'loyalty'`).

## Flujos clave

### Alta de socio (claim)

La app **no crea** el registro del socio — recepción lo crea en el B2B
con número de miembro + correo de contacto; ahí le llega un `claim_pin`
de 6 dígitos. El usuario entra con Google/Apple y reclama su ficha en
`claim_member_screen.dart` → `POST /api/members/claim` (número + PIN,
single-use).
- El campo de número viene **precargado con `CF-`** mediante
  `_MemberNumberFormatter`: el usuario no puede borrar el prefijo, se
  abre directamente el teclado numérico (`TextInputType.number`) y se
  normaliza automáticamente a 5 dígitos (`CF-00000`).
- Si no le llega el código, recepción lo regenera desde el detalle del
  socio en el B2B. Sin vínculo no ve datos del gym.

### Sede del club (flujo por sede)

En fase B el club puede tener varias sedes; la sede activa aparece en la app:

- `branchesProvider` — stream Firestore `branches` (read público para
  autenticados). `Branch.hoursLabel` deriva el horario de
  `open_minutes`/`close_minutes` (cae a `schedule` legacy).
- `activeBranchProvider` — sede efectiva: `selectedBranchIdProvider`
  (SharedPreferences `selected_branch_id`) → `member.branchId` → primera.
- `visibleCourtsProvider` — canchas de la sede activa; el fallback legacy
  que muestra todas solo aplica si el club tiene una única sede.
- UI: `BranchShowcaseCard` en Home (foto, dirección, horario, estado
  ABIERTA/CERRADA → `BranchDetailSheet` con "Cómo llegar" vía
  url_launcher/Maps), chips de sede + filtro en `CourtsScreen`, nombre
  de sede en `CourtScheduleScreen` y en las tarjetas de reserva del Home
  (`CourtBooking.branchId`).
- El selector cambia el filtro; topics FCM `branch_{id}` siguen la
  sede de registro `member.branchId`, no la preferencia de exploración.

### Home

`home_screen.dart` — CTA "¿Juegas hoy?" → tab Reservar, sección
**Mis reservas** (`myCourtBookingsProvider`: confirmed + pending_payment,
con cancelar inline), carrusel de patrocinadores y fila de instructores
(seguidos o sugerencias), pase QR y aforo en vivo. Sin clases.

### Reservas de canchas — por slot de hora

- `courtsProvider` — stream Firestore `courts` (activas).
  `clubConfigProvider` — `config/club` (openHours, slotMinutes,
  cancellationHours, bookingWindowDays, depositPercent, holdMinutes).
- `courtSlotsProvider((courtId, date))` → `GET /api/courts/{id}/slots?date=`
  — el server resuelve disponibilidad por slot (bloqueos, reservas,
  holds pendientes).
- `CourtScheduleScreen` — selector de día (ventana `bookingWindowDays`)
  + rejilla de slots; aceptar un slot abre `_PaymentSheetSheet`.
- `bookCourtSlot()` → `POST /api/courts/{id}/book {date, time}` → si la
  respuesta trae `clientSecret` se presenta `Stripe.instance.presentPaymentSheet`
  (anticipo `depositPercent`, default 50%); el webhook del B2B confirma.
  `status: pending_payment` queda con `hold_expires_at` — la reserva se
  confirma al pagar o expira por cron `court-holds`.
- `cancelCourtBooking()` → `DELETE /api/courts/{id}/book?date&time` —
  respeta `cancellationHours` y reembolsa el anticipo.
- `myCourtBookingsProvider` — stream `bookings` del socio
  (`auth_uid == uid`, `slot_date >= hoy`, confirmed/pending/cancelled/
  expired recientes). `CourtBooking.key = 'courtId|date|time'`.
- Modelos en `data/models/court.dart`: `Court`, `CourtSlot`,
  `CourtSlotsResponse`, `ClubConfig`, `CourtBooking`. Mock demo:
  `mockCourts` + `mockSlotsFor` en `court_providers.dart`.
- **Nunca** escribir `bookings`/`courts` directo — todo vía `ApiClient`.

### Check-in y aforo (FASE B activa)

- QR en `features/checkin` — se muestra con una reserva `confirmed` en la
  sede seleccionada desde 60 minutos antes hasta el final del slot.
  Recepción escanea el número; `POST /api/checkin` valida la reserva,
  sede y ventana en el servidor (no la membresía).
- `branches.current_capacity` se lee directo de Firestore (badge de aforo
  en vivo). El cliente nunca lo escribe; recepción ajusta desde el B2B.
- Auto-checkout del server libera check-ins >90 min; close-day barre todo
  a `dailyStats` — la app no hace nada de esto.

### Push (FCM)

- `push_notification_service.dart`: suscripción a topics
  (`all_members`, `branch_{id}`), foreground en Android via
  `flutter_local_notifications` (canal `push_channel` "Notificaciones",
  requiere desugaring — ya configurado en `build.gradle.kts`), iOS via
  `setForegroundNotificationPresentationOptions`.
- Tap → `data['target']` → tab del shell (tabs: 0 Inicio · 1 Reservar ·
  2 Instructores · 3 Patrocinadores). `target: 'promos'` abre
  `PromotionsScreen` como modal; `type: 'support'` abre el chat;
  `type: 'loyalty'` abre `RewardsScreen`. `auto`/faltante → por `kind`:
  SPONSOR→Patrocinadores (3), resto→Reservar (1). Android necesita el
  intent-filter `FLUTTER_NOTIFICATION_CLICK` en `MainActivity` (ya
  agregado) para que `onMessageOpenedApp` dispare.

### Avatares (sin fotos)

- **Cliente** — `MemberAvatar` (`core/widgets/member_avatar.dart`):
  catálogo icono+gradiente, `users/{doc}.avatar` editable desde el
  perfil (`AvatarPickerSheet`); sin avatar → iniciales.
- **Instructor** — `CoachAvatar` (`core/widgets/coach_avatar.dart`): SVG
  locales `assets/avatars/instructors/{id}.svg` (flutter_svg), el id lo
  asigna el B2B al crear/editar el instructor (`instructors.avatar`).
- `photo_url` de members/instructors ya no se renderiza.

### Perfil y ajustes

- `profile_screen.dart` — se abre al tocar el avatar del HomeHeader
  (no es tab del bottom nav). Muestra reservas activas y menú
  Cuenta (promociones, recompensas, soporte, notificaciones, legal,
  logout). Sin sección de membresía — padel cobra por reserva.
- **Notificaciones**: los toggles viven en
  `features/profile/settings_screen.dart` ("Ajustes") — accesible desde
  Perfil → Cuenta → "Notificaciones". Mantenerlos fuera de la vista
  principal es intencional: evita que el cliente los desactive sin querer
  (son canal comercial del club).

### Lealtad — objetivos y recompensas (OPCIONAL)

- `features/rewards/rewards_screen.dart` — pantalla empujada (no es tab;
  se abre desde Perfil → Cuenta o por push `type: 'loyalty'`). Muestra
  puntos, meta semanal editable
  (2–6 reservas), progreso por día, catálogo `/rewards`, canjes e
  historial de puntos.
- **Nota**: Este módulo es opcional para padel. Si no se usa, eliminar el tab del bottom nav.
- Datos reales: `users/{id}/visits/{yyyy-mm-dd}` (lo escribe el
  backend en check-in concedido — la app solo lee) +
  `users.{weekly_goal|points|goal_awarded_week}`.
- `weekly_goal` sí es escribible por el cliente (whitelist en rules);
  `points` solo se mueven en el backend (`+50` al cumplir la meta).
- Canje → `POST /api/rewards/redeem` `{rewardId}` → código `RWR-XXXXXX`
  que el cliente muestra en recepción (vigente 30 días). Al canjear llega
  push de confirmación; 3 días antes de expirar llega recordatorio.
- **Historial de puntos**: `pointsHistoryProvider` →
  `GET /api/rewards/history` — últimos 50 movimientos. Modelo
  `PointsHistoryEntry` en `data/models/reward.dart`. La pantalla muestra
  cada movimiento con ícono por tipo, delta (+/-) y fecha relativa.
- **Racha extendida**: el backend otorga puntos extra por semanas
  consecutivas cumpliendo la meta (2 sem +25, 4 sem +50, 8 sem +100,
  12 sem +150) — el historial lo refleja como entrada `streak_bonus`.
- Sin Firebase: modo demo con meta local (`demoWeeklyGoalProvider`),
  `mockVisitDates()` y `mockRewards`; historial con datos ficticios.

### Métricas de patrocinadores

`POST /api/ads/track` registra impresiones/taps de anuncios de patrocinadores.

### Soporte (chat con staff)

- `features/support/support_chat_screen.dart` — "Ayuda y soporte" del
  perfil. La conversación (`conversations/{id}` + `messages`) se crea
  **perezosa** en el primer envío (`POST /api/support/conversations`), no
  al abrir la pantalla. Mensajes via `ApiClient`; lectura por stream
  Firestore (rules restringen al `member_id` propio).
- Staff resuelve → el doc se borra; un 404 al enviar reinicia el id y
  recrea en el siguiente mensaje.
- Notificaciones: el cliente se suscribe al topic `member_{memberId}`
  (`syncTopics`); respuesta de staff → push con `data.type='support'`
  → `supportRequests` del `PushNotificationService` → MainShell abre el
  chat (también en cold start). Campanita del HomeHeader =
  `supportStateProvider` (unread de `unread_member`), tap abre el chat.

## Estética Luxury (estilo Spotify) y Micro-interacciones

Toda nueva pantalla, modal o componente en la app **debe mantener el estándar visual y táctil de lujo (inspirado en Spotify)** implementado en el sistema de diseño:

1. **Luz ambiental superior (Ambient Radial Glow)**:
   - Las pantallas principales (`HomeScreen`, `CourtsScreen`, `CourtScheduleScreen`, `InstructorsScreen`, `AlliesScreen`, `PromotionsScreen`, `RewardsScreen`, `ProfileScreen`) envuelven su contenido en un `Stack` con un `RadialGradient` superior (`brand.accent` con `alpha: 0.14–0.22` hacia transparente).
2. **Física táctil universal (`PressableScale` + `AppHaptics`)**:
   - **Nunca usar `GestureDetector` plano sin feedback visual** en tarjetas, píldoras, botones o chips interactivos. Envolver siempre en `PressableScale` (`lib/core/widgets/pressable_scale.dart`), que aplica compresión elástica (`Curves.easeOutCubic` / `Curves.elasticOut`).
   - **Regla de Vibraciones Hápticas**: `PressableScale` tiene `enableHaptic: false` por defecto — **NO usar vibración háptica en navegaciones hacia atrás ni en navegaciones hacia adelante genéricas** (con **excepción del tap en tarjetas de Patrocinadores / Club de beneficios y cupones**, que sí llevan `enableHaptic: true` / `AppHaptics`). Reservar las vibraciones exclusivamente para **recompensas importantes y acciones de valor** (tap en patrocinadores/beneficios, canje de recompensas y cupones, cumplimiento de meta semanal, marcar cancha favorita ❤️, seguir/dejar de seguir instructor, abrir pase QR, confirmar pago y confirmar cierre de sesión).
3. **Jerarquía de respuestas hápticas (`lib/core/utils/haptics.dart`)**:
   - `AppHaptics.light()` / `enableHaptic: true`: Tap en tarjetas de Patrocinadores (`SponsorCarousel`, `_AllyCard`, `CouponCard`).
   - `AppHaptics.selection()`: Ajuste de meta semanal (`2–6`), copiar códigos de recompensa o cupón al portapapeles.
   - `AppHaptics.medium()`: Acciones de valor (canjear beneficio/recompensa, abrir pase QR `CheckInSheet` / `CouponQrSheet`, marcar cancha favorita, seguir instructor, reservar cancha).
   - `AppHaptics.heavy()`: Éxito de vinculación/check-in (`AuthSuccessScreen`), pago completado, canje de recompensa confirmado, confirmación de cierre de sesión, o error con sacudida horizontal (`ClaimMemberScreen`).
4. **Bottom Navigation (`MainShell` + `MainBottomBar`)**:
   - Barra fija de 4 tabs con cristal esmerilado (`ClipRRect` + `BackdropFilter(ImageFilter.blur(sigmaX: 18, sigmaY: 18))` + superficie translúcida `alpha: 0.92`).
   - Íconos `outlined` en reposo que transicionan a `filled` al activarse con escala elástica (sin rayita inferior bajo el texto y **sin vibración háptica al cambiar de tab**).
   - Transición suave entre pestañas (`FadeTransition` + `SlideTransition` sutil).
5. **Indicadores vivos y contadores animados**:
   - **Pulso en vivo**: Las canchas disponibles (`CourtCard`) y el estado activo del QR (`CheckInSheet`) muestran un punto con halo respiratorio (`AnimationController` en repeat reverse).
   - **Contadores numéricos (`TweenAnimationBuilder`)**: El saldo de puntos (`RewardsScreen`) y contadores de reservas animan su conteo progresivo y destellan cuando suben.
6. **Launch, Onboarding y Vinculación (`ClaimMemberScreen`)**:
   - `GymApp` presenta un `_LuxurySplashView` (~720ms) con emblema respirando y pulso háptico antes de revelar `Home` u `Onboarding` con `AnimatedSwitcher`.
   - `OnboardingScreen` usa `PageView` deslizable con barras de progreso superiores tipo *Story* y fondo con halo en paralaje.
   - `ClaimMemberScreen` usa **6 casillas individuales táctiles** para el `claim_pin` con glow en foco, auto-avance, soporte de pegado de 6 dígitos, auto-submit al 6º dígito y sacudida horizontal (`shake`) + `AppHaptics.heavy()` si el código falla.

## Convenciones

- Riverpod `Notifier`/`FutureProvider.family` para estado; streams de
  Firestore para datos en vivo (reservas, aforo).
- Errores del API → `ApiException(statusCode, body)` — mostrar
  `SnackBar` genérico en español ("No se pudo completar la reserva").
- Branding: `context.brand` da `brand.accent/surface/cardBorder/...` —
  no hardcodear colores.
- **Contraste en colores de marca de aliados (`ad.brandColor` / `brand.allyAccent`)**:
  Un anunciante puede elegir tonos oscuros o terrosos (ej. café, verde olivo, azul marino). **Nunca pintar textos ni íconos directamente con `allyColor` sobre fondos oscuros** porque se pierden: usar siempre **`Colors.white`** (o `brand.readableOn(allyColor)` sobre rellenos sólidos) para íconos y textos, y reservar el `allyColor` para **rellenos de píldoras/botones (`Color.alphaBlend`), bordes iluminados, sombras y halos ambientales**.
- Locale México (`es-MX`), fechas de ocurrencia en `YYYY-MM-DD` (la
  misma llave que el server calcula en `America/Mexico_City`).

### Pagos (Stripe)

- **Por reserva** (modelo padel): `bookCourtSlot()` en
  `court_reservations/providers/court_providers.dart` →
  `POST /api/courts/{id}/book` → `clientSecret` →
  `Stripe.instance.initPaymentSheet` + `presentPaymentSheet` → el
  webhook del B2B confirma la reserva (`pending_payment` → `confirmed`).
- `features/payments/checkout_screen.dart` (membresías) queda **dormido**
  — ya no se navega a él; conservar por si se reactiva un plan mensual.
- Android: `MainActivity` extiende `FlutterFragmentActivity` y los temas
  son `Theme.MaterialComponents.*` — **requisitos de flutter_stripe**,
  no revertir.
- `app_bootstrap` setea `Stripe.publishableKey` desde
  `AppConfig.stripePublishableKey` — vacío = el pago de reserva falla;
  configurar `pk_test_...`/`pk_live_...`.

## Pendientes conocidos

- **IDs de plataforma**: `com.klayclub.app` (Android applicationId +
  iOS bundle ID).
  Necesita configurar nuevos registros Firebase por tenant.
- **App Check**: el cliente activa Play Integrity (Android) / DeviceCheck
  (iOS) en `app_bootstrap.dart` — debug usa los providers de
  depuración (registrar el token que imprime la consola en Firebase
  Console → App Check → Apps). **Web no activado** (requeriría reCAPTCHA
  — decisión tomada). Para que muerda de verdad falta en Firebase
  Console: registrar la app Android con Play Integrity + la SHA-256 de
  firma, y prender **enforcement** por producto (Firestore, Auth).
- **SHA de firma (Android)**: el SHA-1 del debug keystore necesita ser
  registrado en la app nueva de Firebase Console.
- **bookings stream**: acotado a `slot_date >= hoy` — usa el índice
  compuesto `(auth_uid, slot_date)` para reservas de canchas; reservas pasadas no se
  releen.

- **QR firmado rotativo = código muerto**: `QrPassCard` +
  `qrTokenProvider` (+ `verifyQrToken`/`QR_SIGNING_KEY` en el B2B)
  están implementados pero **nadie los usa** — el check-in real es el
  `CheckInSheet` con el número de cliente en QR plano. Si se reactiva:
  firmar server-side (la key compilada en el binario no es secreta y
  debe igualar la env de Vercel) y validar frescura de `issuedAt`.
- **Stripe keys**: flujo completo; falta `stripePublishableKey`
  (`app_config.dart`, `pk_test_...`) y las secret del B2B.
- Ver "Deuda conocida" en el `AGENTS.md` del B2B para pendientes
  compartidos (cron close-day, bookings sin TTL, etc.).
