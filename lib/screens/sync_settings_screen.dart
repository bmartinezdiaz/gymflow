import 'package:flutter/material.dart';

import '../services/web_bridge.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class SyncSettingsScreen extends StatefulWidget {
  final GymStore store;
  const SyncSettingsScreen({super.key, required this.store});

  @override
  State<SyncSettingsScreen> createState() => _SyncSettingsScreenState();
}

class _SyncSettingsScreenState extends State<SyncSettingsScreen> {
  late TextEditingController _clientIdCtrl;
  late TextEditingController _folderCtrl;
  late TextEditingController _sheetCtrl;

  @override
  void initState() {
    super.initState();
    final cfg = widget.store.syncConfig;
    _clientIdCtrl = TextEditingController(text: cfg.clientId);
    _folderCtrl = TextEditingController(text: cfg.folderName);
    _sheetCtrl = TextEditingController(text: cfg.spreadsheetName);
  }

  @override
  void dispose() {
    _clientIdCtrl.dispose();
    _folderCtrl.dispose();
    _sheetCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndSync({bool forceConsent = false}) async {
    final prev = widget.store.syncConfig;
    final nextFolder = _folderCtrl.text.trim().isEmpty
        ? 'GymFlow - Rutinas'
        : _folderCtrl.text.trim();
    final nextSheet = _sheetCtrl.text.trim().isEmpty
        ? 'GymFlow_Registros'
        : _sheetCtrl.text.trim();
    final nameChanged =
        nextFolder != prev.folderName || nextSheet != prev.spreadsheetName;

    await widget.store.updateSyncConfig(
      prev.copyWith(
        clientId: _clientIdCtrl.text.trim(),
        folderName: nextFolder,
        spreadsheetName: nextSheet,
        clearSpreadsheet: nameChanged,
      ),
    );

    final ok = await widget.store.syncWithGoogleSheets(forceConsent: forceConsent);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (widget.store.lastSyncMessage ?? '¡Sincronización completada!')
              : (widget.store.lastSyncError ?? 'No se pudo sincronizar.'),
        ),
      ),
    );
  }

  Future<void> _openChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text(
            'Cambiar contraseña',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña actual'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                  hintText: 'Mínimo 4 caracteres',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirmar nueva contraseña',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: const TextStyle(color: AppColors.coral, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (newCtrl.text != confirmCtrl.text) {
                  setDialogState(() => error = 'Las contraseñas nuevas no coinciden.');
                  return;
                }
                final res = await widget.store.changePassword(
                  currentPassword: currentCtrl.text,
                  newPassword: newCtrl.text,
                );
                if (res.ok) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Contraseña actualizada.')),
                    );
                  }
                } else {
                  setDialogState(() => error = res.error);
                }
              },
              child: const Text('Actualizar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.store.syncConfig;
    final settings = widget.store.settings;
    final pending = widget.store.pendingSyncCount;
    final user = widget.store.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        const Text(
          'Cuenta, Drive & Ajustes',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 14),

        if (user != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            color: Color(0xFF04120A),
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openChangePasswordDialog,
                          icon: const Icon(Icons.key_rounded, size: 17),
                          label: const Text('Contraseña'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await widget.store.logout();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.coral,
                            side: BorderSide(
                                color: AppColors.coral.withOpacity(0.5)),
                          ),
                          icon: const Icon(Icons.logout_rounded, size: 17),
                          label: const Text('Cerrar sesión'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Google Sheets Sync Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.table_chart_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Google Sheets en tu Drive',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            cfg.lastSyncAt != null
                                ? 'Última sync: ${Formatters.relativeTime(cfg.lastSyncAt!)}'
                                : 'Crea automáticamente tu carpeta y hoja de cálculo',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        pending == 0
                            ? Icons.check_circle_rounded
                            : Icons.cloud_upload_rounded,
                        size: 18,
                        color: pending == 0 ? AppColors.primary : AppColors.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pending == 0
                              ? 'Todo tu historial está al día.'
                              : '$pending registro(s) local(es) pendientes de subir.',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.store.lastSyncError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.coralSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.coral.withOpacity(0.5)),
                    ),
                    child: Text(
                      widget.store.lastSyncError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _clientIdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Google OAuth Client ID (Web)',
                    hintText: '1234567890-xxxx.apps.googleusercontent.com',
                  ),
                  onChanged: (v) {
                    widget.store.updateSyncConfig(cfg.copyWith(clientId: v.trim()));
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _folderCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Carpeta en Drive',
                          hintText: 'GymFlow - Rutinas',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _sheetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Archivo Sheet',
                          hintText: 'GymFlow_Registros',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: cfg.autoSync,
                  activeColor: AppColors.primary,
                  title: const Text(
                    'Sincronizar al terminar entreno',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Sube nuevas series y medidas automáticamente si la sesión está activa',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  onChanged: (v) => widget.store
                      .updateSyncConfig(cfg.copyWith(autoSync: v)),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: widget.store.isSyncing ? null : () => _saveAndSync(),
                    icon: widget.store.isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF04120A),
                            ),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      widget.store.isSyncing
                          ? 'Sincronizando con Google...'
                          : (cfg.spreadsheetId == null
                              ? 'Conectar, crear carpeta y sincronizar'
                              : 'Sincronizar ahora con Google Sheets'),
                    ),
                  ),
                ),
                if (cfg.spreadsheetUrl != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => WebBridge.openUrl(cfg.spreadsheetUrl!),
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: const Text('Abrir mi Google Sheet'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: widget.store.disconnectGoogle,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.coral,
                        ),
                        child: const Text('Salir'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  shape: Border(),
                  title: Text(
                    '¿Cómo activar Google Sheets en 3 minutos?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                  children: [
                    Text(
                      '1. Entra a console.cloud.google.com y crea un proyecto gratis (ej. GymFlow).\n'
                      '2. En "APIs y servicios > Biblioteca", habilita: Google Drive API y Google Sheets API.\n'
                      '3. En "Pantalla de consentimiento OAuth", elige Externo, agrega tu correo como Usuario de prueba y el permiso ".../auth/drive.file".\n'
                      '4. En "Credenciales > Crear ID de cliente OAuth > Aplicación web", agrega en "Orígenes de JavaScript autorizados" la URL donde abres la app (ej. http://localhost:8080 o tu URL de GitHub Pages).\n'
                      '5. Copia el Client ID aquí arriba y toca "Conectar". GymFlow creará tu carpeta y la hoja con las pestañas Registros, Rutinas, Medidas y Resumen_PRs.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // App Preferences Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preferencias de Entrenamiento',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Unidad de peso',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'kg', label: Text('kg')),
                        ButtonSegment(value: 'lb', label: Text('lb')),
                      ],
                      selected: {settings.weightUnit},
                      onSelectionChanged: (s) {
                        widget.store.updateSettings(
                          settings.copyWith(weightUnit: s.first),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Descanso por defecto',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DropdownButton<int>(
                      value: settings.defaultRestSeconds,
                      dropdownColor: AppColors.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      items: const [60, 75, 90, 120, 150, 180]
                          .map(
                            (sec) => DropdownMenuItem(
                              value: sec,
                              child: Text('${sec}s', style: monoStyle),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          widget.store.updateSettings(
                            settings.copyWith(defaultRestSeconds: v),
                          );
                        }
                      },
                    ),
                  ],
                ),
                const Divider(height: 22),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: settings.autoStartRestTimer,
                  activeColor: AppColors.primary,
                  title: const Text(
                    'Iniciar descanso al completar serie',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  onChanged: (v) => widget.store.updateSettings(
                    settings.copyWith(autoStartRestTimer: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: settings.soundEnabled,
                  activeColor: AppColors.primary,
                  title: const Text(
                    'Sonido y vibración al terminar descanso',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  onChanged: (v) => widget.store.updateSettings(
                    settings.copyWith(soundEnabled: v),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Local Backup Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Exportación y Respaldo Local',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Descarga tus registros en cualquier momento aunque estés offline.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          widget.store.exportWorkoutsCsv();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Archivo CSV descargado.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Exportar CSV'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          widget.store.exportJsonBackup();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Backup JSON descargado.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.data_object_rounded, size: 18),
                        label: const Text('Backup JSON'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
