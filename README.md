# Fluva

Aplicación móvil en **Flutter (Material 3)** para el seguimiento del ciclo menstrual y bienestar diario, diseñada con arquitectura **100% local (Offline-First)**, interfaz íntegra en español y cero costes de servidor.

## Características principales

- **Privacidad total y coste cero:** Todos los registros se guardan localmente en el dispositivo mediante `sqflite` y `shared_preferences`, sin cuentas ni servidores externos.
- **100% gratuita (sin muros de pago):** Todas las funciones desbloqueadas, con soporte preparado para banners discretos de AdMob (`AdBannerPlaceholder`) usando IDs oficiales de prueba de Google.
- **Onboarding inicial guiado:** Configuración rápida de último periodo, duración media del ciclo y duración del sangrado con validación de fechas.
- **Pantalla Hoy (Dashboard):** Indicador circular de fase actual (*Menstrual, Folicular, Ovulación, Lútea*), día del ciclo, cuenta atrás, registro rápido de periodo y recomendación diaria dinámica.
- **Calendario interactivo:** Código de colores para días de regla, predicciones futuras, ventana fértil y ovulación estimada, con edición completa al pulsar cualquier día.
- **Registro diario completo:** Intensidad del flujo, síntomas físicos con iconos, estado de ánimo y notas personales.
- **Motor inteligente de consejos y Guía:** Recomendaciones adaptadas a la fase actual y a los síntomas registrados hoy, además de artículos educativos por categorías.
- **Estadísticas e historial:** Cálculo automático de medias reales conforme se registran ciclos, gráficos de regularidad y frecuencia de síntomas.
- **Notificaciones locales y copias JSON:** Recordatorios configurables antes del periodo y en ventana fértil, modo claro/oscuro y exportación/importación en formato JSON.

## Estructura del proyecto

- `lib/config/` — Temas Material 3 (claro y oscuro) y configuración de AdMob.
- `lib/models/` — Modelos de dominio (`DailyLog`, `CycleSettings`, `CycleRecord`, fases, síntomas y estados de ánimo).
- `lib/data/` — Base de datos SQLite (`LocalDatabase`) y motor local de recomendaciones/artículos (`RecommendationsEngine`).
- `lib/services/` — Cálculo del ciclo (`CycleCalculator`), preferencias, notificaciones locales y copias de seguridad JSON.
- `lib/controllers/` — Estado reactivo centralizado (`CycleController`).
- `lib/widgets/` — Anillo del ciclo, modal de registro diario, gráficos y banner publicitario.
- `lib/screens/` — Onboarding, Hoy, Calendario, Consejos, Estadísticas y Ajustes.

## Ejecución y pruebas

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
