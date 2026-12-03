import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Gestor de consentimiento RGPD (UE/EEE y Reino Unido) mediante Google User
/// Messaging Platform (UMP), integrado en google_mobile_ads.
///
/// Se ejecuta antes de inicializar AdMob y permite reabrir el formulario de
/// preferencias de anuncios desde la pantalla de Ajustes.
class ConsentService {
  ConsentService._();
  static final ConsentService instance = ConsentService._();

  bool _isPrivacyOptionsRequired = false;

  bool get isPrivacyOptionsRequired => _isPrivacyOptionsRequired;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  /// Solicita la actualización del estado de consentimiento RGPD y muestra el
  /// formulario UMP si el usuario se encuentra en una región que lo requiere.
  Future<void> gatherConsentIfRequired() async {
    if (!_isSupportedPlatform) return;

    final completer = Completer<void>();
    try {
      final params = ConsentRequestParameters();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          try {
            ConsentForm.loadAndShowConsentFormIfRequired((formError) async {
              await _refreshPrivacyOptionsStatus();
              if (!completer.isCompleted) completer.complete();
            });
          } catch (_) {
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError error) {
          if (!completer.isCompleted) completer.complete();
        },
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete();
    }

    await completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {},
    );
  }

  Future<void> _refreshPrivacyOptionsStatus() async {
    try {
      final status =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      _isPrivacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      _isPrivacyOptionsRequired = false;
    }
  }

  /// Muestra el formulario UMP para modificar el consentimiento de anuncios.
  /// Devuelve true si se pudo abrir el formulario oficial de Google UMP.
  Future<bool> showPrivacyOptionsForm() async {
    if (!_isSupportedPlatform) return false;

    final completer = Completer<bool>();
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? formError) {
        if (!completer.isCompleted) {
          completer.complete(formError == null);
        }
      });
    } catch (_) {
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () => false,
    );
  }
}
