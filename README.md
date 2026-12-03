# Fluva

Aplicación móvil en **Flutter (Material 3)** para el seguimiento del ciclo menstrual y bienestar diario, diseñada con arquitectura **100% local (Offline-First)**, interfaz íntegra en español y preparada para publicar en **Google Play Store**.

## Características principales

- **Privacidad total y coste cero:** Todos los registros se guardan exclusivamente en el dispositivo mediante `sqflite` y `shared_preferences`, sin cuentas ni servidores externos.
- **100% gratuita y lista para Google Play (UE/RGPD):**
  - Banner reutilizable `AdBannerPlaceholder` con `google_mobile_ads`.
  - Flujo de consentimiento RGPD con **Google User Messaging Platform (UMP)** (`ConsentService`) y opción en Ajustes para cambiar preferencias de anuncios.
  - Pantalla **Privacidad y Aviso Legal** dentro de la app y política pública lista para GitHub Pages en [`docs/privacy-policy.html`](docs/privacy-policy.html).
- **Onboarding inteligente en 2 pasos:** Pregunta si tienes la regla en este momento (con accesos rápidos *Hoy / Ayer / Elegir fecha* o *"No me acuerdo"* para entrar 100% vacía) y permite ajustar ciclo (`18–45` días) y sangrado (`2–10` días).
- **Predicción adaptativa real:** Aprende tu media real a partir de 2 o más reglas registradas, filtra huecos atípicos (ej. meses sin usar la app) y adapta la ovulación (`media_real - 14`) y ventana fértil (5 días previos + ovulación).
- **Retraso menstrual empático y sin alarmismo:** Detecta retrasos automáticamente con causas cotidianas y aviso médico obligatorio.
- **Motor dinámico de consejos:** Múltiples variantes con rotación diaria por día del año, prioridad inteligente (*Síntomas → Retraso → Fase → Estado vacío*) y exploración por temas desplegables.
- **Estadísticas, notificaciones locales y copias JSON:** Comparativa de media calculada vs. valor inicial, gráficos limpios, recordatorios locales y exportación/importación JSON.

## Preparación antes de subir a Google Play Console

1. **Correo de soporte:** Reemplaza `[TU_EMAIL_DE_CONTACTO]` en `lib/screens/privacy_legal_screen.dart` y `docs/privacy-policy.html`.
2. **Política de privacidad pública (GitHub Pages):** En GitHub ve a *Settings → Pages → Deploy from a branch → `main` / `/docs`*. Tu URL pública será `https://<tu-usuario>.github.io/Fluva/privacy-policy.html`.
3. **ID de paquete (`applicationId`):** Configurado actualmente como `com.fluva.fluva` en `android/app/build.gradle.kts` (`compileSdk = 36`, `targetSdk = 35`). Puedes personalizarlo ahí antes de tu primera subida.
4. **IDs reales de AdMob:** Reemplaza los IDs oficiales de prueba de Google en `android/app/src/main/AndroidManifest.xml` (`com.google.android.gms.ads.APPLICATION_ID`) y `lib/config/ad_config.dart`, y configura tu mensaje RGPD en la consola de AdMob.

## Ejecución, pruebas y compilación

```bash
flutter pub get
flutter analyze
flutter test
flutter run

# Generar Android App Bundle (.aab) para Google Play
flutter build appbundle --release
```
