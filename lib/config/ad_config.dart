import 'package:flutter/foundation.dart';

/// Configuración centralizada de anuncios con los IDs de prueba oficiales de Google.
/// Antes de publicar en producción en Google Play, reemplaza el ID por tu bloque real.
class AdConfig {
  AdConfig._();

  static String get bannerAdUnitId {
    if (kIsWeb) return '';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'ca-app-pub-3940256099942544/6300978111';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    return '';
  }
}
