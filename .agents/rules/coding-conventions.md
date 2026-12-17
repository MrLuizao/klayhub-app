# Convenciones de Código — RIR-HUB App (Flutter)

## ⚡ Regla de Oro: Agilidad y Pruebas
- **NO ejecutar pruebas unitarias (`flutter test`, etc.) de forma automática**: Solo cuando el usuario lo solicite explícitamente.
- **Flujo ágil y directo**: Modificaciones directas, precisas y concisas.
- **Validación ligera de sintaxis**: La única verificación tras cambios es `flutter analyze` (debe quedar en 0 issues).

## Arquitectura y Estado (Riverpod)
- State management con **Riverpod** (StateNotifierProvider, FutureProvider, StreamProvider).
- Separación de capas:
  - `lib/core/`: Config, clientes de API, servicios singleton (FCM, auth).
  - `lib/data/`: Modelos (`fromFirestore`, `toJson`) y repositorios de solo lectura.
  - `lib/features/`: Pantallas y widgets agrupados por feature.
- **Inmutabilidad**: Modelos inmutables con métodos `copyWith` cuando sea necesario.

## Escritura de Datos y Firestore
- **La app NUNCA escribe colecciones críticas directamente en Firestore**:
  - `bookings`, `checkins`, `classes`, `branches.current_capacity` **NO se escriben desde Flutter**.
  - Todo cambio pasa obligatoriamente por el API del B2B vía `ApiClient` (`POST /api/...`) usando Bearer ID token.
- **Campos escribibles por el socio en Firestore (whitelist en rules)**:
  - `users/{id}.avatar`: Id del catálogo `memberAvatarCatalog`.
  - `users/{id}.weekly_goal`: Meta semanal (entre 2 y 6 días).

## UI / UX
- **Tema**: Dark mode predominante con paleta **Punto 30** (`#080C23` fondo, `#111737` superficie, `#1E22AA` azul club, `#B1D600` verde pelota).
- **Prohibido efectos sombreados (`BoxShadow`, `elevation > 0`):** nunca usar `BoxShadow` ni sombras en botones, tarjetas, modales o avatares. Usar bordes limpios (`Border.all(color: brand.cardBorder)`) para jerarquía visual.
- **Prohibido flechas en botones de acción (`arrow_forward`, `chevron_right`):** los botones y CTAs deben ser limpios (solo icono principal + texto), nunca agregar flechas al final.
- **Degradados desactivados por defecto:** usar colores sólidos planos del tema (`brand.accent`, `brand.accentDark`, `brand.surface`, `brand.background`). Solo se habilitan vía `BrandConfig.useGradients = true` cuando un cliente lo solicite explícitamente.
- **Idioma**: Español (México) para todos los textos de la interfaz.
- **Avatares**:
  - Socio: Usar `MemberAvatar` (`core/widgets/member_avatar.dart`), icono lucide + color sólido. No se usa `photo_url`.
  - Coach: Usar `CoachAvatar` (`core/widgets/coach_avatar.dart`), SVG local en `assets/avatars/coaches/`.
