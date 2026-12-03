import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';

/// Aviso médico informativo obligatorio, mostrado de forma discreta en Consejos,
/// en la tarjeta de retraso menstrual y ante dolores o síntomas persistentes.
class MedicalDisclaimerCard extends StatelessWidget {
  const MedicalDisclaimerCard({
    super.key,
    this.compact = false,
  });

  static const String disclaimerText =
      'Esta aplicación tiene fines meramente informativos y de seguimiento personal; '
      'no sustituye el diagnóstico ni el consejo médico profesional. Si el retraso se '
      'prolonga, el dolor es muy intenso o notas algo inusual, consulta con un '
      'profesional de la salud o ginecólogo.';

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: palette.follicularSoft.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.follicularColor.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            size: compact ? 18 : 20,
            color: palette.follicularColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              disclaimerText,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.38,
                fontSize: compact ? 11.5 : 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
