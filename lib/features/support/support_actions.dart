import 'package:flutter/material.dart';

/// Contexto opcional desde el que el socio abrió el chat de soporte.
/// Se envía al backend junto al mensaje para que el agente IA conozca
/// la sede, pantalla o flujo actual sin que el socio tenga que explicarlo.
class SupportContext {
  const SupportContext({
    required this.screen,
    required this.label,
    this.entityId,
    this.suggestedPrompts = const [],
  });

  final String screen;
  final String label;
  final String? entityId;
  final List<String> suggestedPrompts;

  Map<String, dynamic> toJson() => {
    'screen': screen,
    'label': label,
    if (entityId != null) 'entityId': entityId,
  };
}

/// Acción ejecutable de 1 tap adjunta a una respuesta del agente IA.
///
/// Soporta dos fuentes:
/// 1. Estructurada desde Firestore (`messages/{id}.actions`) cuando el B2B
///    emite tool-calls / acciones explícitas.
/// 2. Inferida en cliente (`inferFromText`) como fallback inteligente cuando
///    la respuesta del bot solo trae texto plano.
class SupportAction {
  const SupportAction({
    required this.type,
    required this.label,
    this.payload = const {},
  });

  final String type;
  final String label;
  final Map<String, dynamic> payload;

  static SupportAction? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final type = raw['type']?.toString().trim() ?? '';
    final label = raw['label']?.toString().trim() ?? '';
    if (type.isEmpty || label.isEmpty) return null;
    final rawPayload = raw['payload'];
    final payload = rawPayload is Map
        ? rawPayload.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    return SupportAction(type: type, label: label, payload: payload);
  }

  static List<SupportAction> parseList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map(fromJson).whereType<SupportAction>().toList();
  }

  /// Fallback inteligente cuando el mensaje del bot no trae `actions`
  /// explícitas: detecta hasta 2 accesos directos de alta confianza.
  static List<SupportAction> inferFromText(String text) {
    final lower = text.toLowerCase();
    final found = <SupportAction>[];

    void addOnce(String type, String label) {
      if (found.length >= 2) return;
      if (found.any((a) => a.type == type)) return;
      found.add(SupportAction(type: type, label: label));
    }

    if (lower.contains('código qr') ||
        lower.contains('codigo qr') ||
        lower.contains('pase qr') ||
        lower.contains('check-in') ||
        lower.contains('checkin')) {
      addOnce('open_qr', 'Abrir pase QR');
    }

    if (lower.contains('membresía') ||
        lower.contains('membresia') ||
        lower.contains('renovar') ||
        lower.contains('upgrade') ||
        lower.contains('cambiar de plan') ||
        lower.contains('tu plan')) {
      addOnce('open_payments', 'Ver planes y pagos');
    }

    if (lower.contains('recompensa') ||
        lower.contains('premio') ||
        lower.contains('canje') ||
        lower.contains('puntos') ||
        lower.contains('rwr-')) {
      addOnce('open_rewards', 'Ir a Premios');
    }

    if (lower.contains('reservar') ||
        lower.contains('reserva') ||
        lower.contains('clase') ||
        lower.contains('aforo') ||
        lower.contains('sede')) {
      addOnce('open_explore', 'Explorar sedes y clases');
    }

    if (lower.contains('aliado') ||
        lower.contains('patrocinador') ||
        lower.contains('beneficio')) {
      addOnce('open_allies', 'Ver Patrocinadores');
    }

    if (lower.contains('cupón') ||
        lower.contains('cupon') ||
        lower.contains('descuento') ||
        lower.contains('promo')) {
      addOnce('open_promos', 'Ver Promos');
    }

    return found;
  }

  IconData get icon => switch (type) {
    'open_qr' => Icons.qr_code_2_rounded,
    'open_payments' => Icons.workspace_premium_rounded,
    'open_rewards' => Icons.emoji_events_rounded,
    'open_explore' || 'open_branch' => Icons.fitness_center_rounded,
    'open_allies' => Icons.handshake_rounded,
    'open_promos' => Icons.local_offer_rounded,
    'book_class' => Icons.event_available_rounded,
    'cancel_class' => Icons.event_busy_rounded,
    _ => Icons.arrow_forward_rounded,
  };
}
