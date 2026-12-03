import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../models/cycle_models.dart';
import '../services/consent_service.dart';
import 'privacy_legal_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  Future<void> _showExportSheet(BuildContext context) async {
    final jsonBackup = controller.buildBackupJson();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exportar copia de seguridad (JSON)',
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Guarda este archivo o texto JSON en un lugar seguro para restaurar tus ciclos en otro teléfono sin usar la nube.',
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await controller.shareBackup();
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Compartir archivo JSON'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: jsonBackup));
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copia JSON copiada al portapapeles'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Copiar JSON al portapapeles'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final rawJson = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportBackupDialog(),
    );
    if (rawJson == null || rawJson.trim().isEmpty || !context.mounted) return;

    try {
      final importedCount = await controller.importBackupJson(rawJson);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Copia restaurada correctamente ($importedCount días importados)',
          ),
        ),
      );
    } on FormatException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(e.message),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: const Text('No se pudo leer el archivo JSON proporcionado.'),
        ),
      );
    }
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Borrar todos los datos?'),
        content: const Text(
          'Esta acción eliminará permanentemente de este dispositivo todos tus periodos, síntomas, notas y preferencias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sí, borrar todo'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await controller.resetAllData();
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final palette = FluvaPalette.of(context);
        final CycleSettings settings = controller.settings;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Ajustes'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                // 1. Apariencia (Claro / Oscuro / Sistema)
                Text(
                  'Apariencia',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tema de la aplicación',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_rounded, size: 18),
                                label: Text('Sistema'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_rounded, size: 18),
                                label: Text('Claro'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_rounded, size: 18),
                                label: Text('Oscuro'),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (selection) {
                              controller.updateSettings(
                                settings.copyWith(themeMode: selection.first),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Ajustes manuales del ciclo
                Text(
                  'Parámetros del ciclo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        _InlineDurationRow(
                          label: 'Duración base del ciclo',
                          value: settings.averageCycleLength,
                          min: 18,
                          max: 45,
                          onChanged: (v) => controller.updateSettings(
                            settings.copyWith(averageCycleLength: v),
                          ),
                        ),
                        const Divider(height: 20),
                        _InlineDurationRow(
                          label: 'Duración base del sangrado',
                          value: settings.averagePeriodLength,
                          min: 2,
                          max: 10,
                          onChanged: (v) => controller.updateSettings(
                            settings.copyWith(averagePeriodLength: v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Notificaciones locales
                Text(
                  'Recordatorios discretos',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: settings.notifyBeforePeriod,
                        onChanged: (val) => controller.updateSettings(
                          settings.copyWith(notifyBeforePeriod: val),
                        ),
                        secondary: Icon(
                          Icons.notifications_active_outlined,
                          color: palette.periodColor,
                        ),
                        title: const Text(
                          'Avisar antes del periodo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Recibe un aviso local ${settings.notifyDaysBefore} ${settings.notifyDaysBefore == 1 ? 'día' : 'días'} antes',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      if (settings.notifyBeforePeriod)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Wrap(
                            spacing: 8,
                            children: [1, 2, 3, 5].map((days) {
                              final selected = settings.notifyDaysBefore == days;
                              return ChoiceChip(
                                label: Text(
                                  days == 1 ? '1 día antes' : '$days días antes',
                                ),
                                selected: selected,
                                onSelected: (_) => controller.updateSettings(
                                  settings.copyWith(notifyDaysBefore: days),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      const Divider(height: 1),
                      SwitchListTile.adaptive(
                        value: settings.notifyFertileWindow,
                        onChanged: (val) => controller.updateSettings(
                          settings.copyWith(notifyFertileWindow: val),
                        ),
                        secondary: Icon(
                          Icons.auto_awesome_outlined,
                          color: palette.fertileColor,
                        ),
                        title: const Text(
                          'Aviso de ventana fértil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Notificación al comenzar tus días fértiles estimados',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 4. Copia de seguridad y privacidad
                Text(
                  'Tus datos y copias de seguridad',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.upload_file_rounded,
                          color: palette.follicularColor,
                        ),
                        title: const Text(
                          'Exportar copia de seguridad (JSON)',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Guarda o comparte todos tus registros locales',
                        ),
                        onTap: () => _showExportSheet(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.download_rounded,
                          color: palette.ovulationColor,
                        ),
                        title: const Text(
                          'Importar copia de seguridad (JSON)',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Restaura tus datos desde una copia anterior',
                        ),
                        onTap: () => _showImportDialog(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.delete_forever_rounded,
                          color: theme.colorScheme.error,
                        ),
                        title: Text(
                          'Borrar todos los datos',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        subtitle: const Text(
                          'Elimina el historial del teléfono y reinicia la app',
                        ),
                        onTap: () => _confirmDeleteAll(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 5. Privacidad, consentimiento RGPD y Aviso Legal
                Text(
                  'Legal y privacidad',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.tune_rounded,
                          color: palette.lutealColor,
                        ),
                        title: const Text(
                          'Gestionar preferencias de anuncios / privacidad',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Configura tu consentimiento RGPD para anuncios (Google UMP)',
                        ),
                        onTap: () async {
                          final opened = await ConsentService.instance
                              .showPrivacyOptionsForm();
                          if (!context.mounted) return;
                          if (!opened) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tus preferencias de anuncios RGPD se mostrarán aquí cuando el formulario UMP de AdMob esté activo para tu región.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.privacy_tip_outlined,
                          color: palette.follicularColor,
                        ),
                        title: const Text(
                          'Privacidad y Aviso Legal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Política de Privacidad local, AdMob y Aviso Médico',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PrivacyLegalScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InlineDurationRow extends StatelessWidget {
  const _InlineDurationRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 56,
          child: Text(
            '$value d',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}

class _ImportBackupDialog extends StatefulWidget {
  const _ImportBackupDialog();

  @override
  State<_ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends State<_ImportBackupDialog> {
  late final TextEditingController _jsonController;

  @override
  void initState() {
    super.initState();
    _jsonController = TextEditingController();
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Importar copia JSON'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pega aquí el contenido JSON exportado previamente desde Fluva:',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jsonController,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: '{"app": "Fluva", ...}',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_jsonController.text),
          child: const Text('Restaurar'),
        ),
      ],
    );
  }
}
