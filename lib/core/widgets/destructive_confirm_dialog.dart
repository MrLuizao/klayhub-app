import 'package:flutter/material.dart';

import '../branding/brand.dart';
import '../utils/haptics.dart';
import 'pressable_scale.dart';

/// Diálogo de confirmación destructiva estandarizado (sin sombras en botones).
class DestructiveConfirmDialog {
  DestructiveConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    String cancelLabel = 'Cancelar',
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (dialogContext) {
        final brand = dialogContext.brand;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            decoration: BoxDecoration(
              color: brand.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: brand.occupancyHigh.withValues(alpha: 0.28),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 32,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: brand.occupancyHigh.withValues(alpha: 0.14),
                    border: Border.all(
                      color: brand.occupancyHigh.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 26,
                    color: brand.occupancyHigh,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: brand.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: PressableScale(
                        onTap: () => Navigator.of(dialogContext).pop(false),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: brand.background,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: brand.cardBorder),
                          ),
                          child: Text(
                            cancelLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: brand.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PressableScale(
                        enableHaptic: false,
                        onTap: () {
                          AppHaptics.heavy();
                          Navigator.of(dialogContext).pop(true);
                        },
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: brand.occupancyHigh,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            confirmLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result == true;
  }
}
