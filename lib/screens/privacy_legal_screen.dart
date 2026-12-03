import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../widgets/medical_disclaimer_card.dart';

class PrivacyLegalScreen extends StatelessWidget {
  const PrivacyLegalScreen({super.key});

  static const String supportEmail = '[TU_EMAIL_DE_CONTACTO]';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacidad y Aviso Legal'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            // 1. Política de Privacidad
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: palette.follicularSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.privacy_tip_outlined,
                            color: palette.follicularColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '1. Política de Privacidad',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _PolicyBlock(
                      title: 'Almacenamiento 100% local en tu dispositivo',
                      body:
                          'Todos los datos que registras en Fluva (fechas de tu ciclo menstrual, intensidad de flujo, síntomas, estado de ánimo, notas personales y recordatorios) se guardan exclusivamente de forma local en tu dispositivo. El desarrollador no tiene acceso a tu información personal ni la envía a ningún servidor externo.',
                    ),
                    const SizedBox(height: 12),
                    _PolicyBlock(
                      title: 'Anuncios con Google AdMob y RGPD',
                      body:
                          'Para ofrecer todas las funciones de forma 100% gratuita, Fluva utiliza Google AdMob. Google y sus socios publicitarios pueden recopilar identificadores del dispositivo (como el Advertising ID), dirección IP aproximada y datos de diagnóstico o rendimiento para mostrar anuncios y prevenir el fraude. En la Unión Europea y el EEE, puedes gestionar tu consentimiento en cualquier momento desde Ajustes > "Gestionar preferencias de anuncios / privacidad".',
                    ),
                    const SizedBox(height: 12),
                    _PolicyBlock(
                      title: 'Cómo borrar tus datos',
                      body:
                          'Tienes control total sobre tu información. Puedes eliminar permanentemente todos tus registros en cualquier momento desde Ajustes pulsando en "Borrar todos los datos", o simplemente desinstalando la aplicación de tu teléfono.',
                    ),
                    const SizedBox(height: 12),
                    _PolicyBlock(
                      title: 'Contacto y soporte',
                      body:
                          'Si tienes preguntas sobre esta Política de Privacidad o sobre el funcionamiento de Fluva, puedes escribirnos a: $supportEmail.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 2. Aviso Médico (Health Disclaimer)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: palette.periodSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.health_and_safety_outlined,
                            color: palette.periodColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '2. Aviso Médico (Health Disclaimer)',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const MedicalDisclaimerCard(),
                    const SizedBox(height: 12),
                    Text(
                      'Fluva no es un dispositivo médico ni está destinada a diagnosticar, tratar, curar ni prevenir ninguna enfermedad. Las fechas estimadas de próximos periodos, ovulación y ventana fértil son cálculos orientativos basados en tus registros anteriores y no deben utilizarse como método anticonceptivo.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.45,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyBlock extends StatelessWidget {
  const _PolicyBlock({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: theme.textTheme.bodySmall?.copyWith(
            height: 1.45,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}
