import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/app_settings.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';
import '../widgets/app_page.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _username = '';
  String _cacheSize = '…';
  late TextEditingController _serverController;
  bool _saving = false;
  bool _clearing = false;
  bool _loopDefault = false;
  bool _cycleVariants = false;
  bool _forceTimingRegen = false;

  // Tracks which maintenance job is currently running (null = none)
  String? _maintenanceRunning;

  @override
  void initState() {
    super.initState();
    _serverController = TextEditingController();
    _load();
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final username = await AuthService.getUsername() ?? '';
    final prefs = await SharedPreferences.getInstance();
    final serverUrl = prefs.getString('server_url') ?? '';
    final cacheSize = await _computeCacheSize();
    setState(() {
      _username = username;
      _serverController.text = serverUrl;
      _cacheSize = cacheSize;
      _loopDefault = prefs.getBool('lesson_loop_default') ?? false;
      _cycleVariants = prefs.getBool('lesson_cycle_variants') ?? false;
    });
  }

  Future<String> _computeCacheSize() async {
    if (kIsWeb) return '';
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final outputDir = Directory('${docsDir.path}/output');
      if (!await outputDir.exists()) return '0 B';
      int total = 0;
      await for (final entity in outputDir.list(recursive: true)) {
        if (entity is File) total += await entity.length();
      }
      if (total < 1024) return '$total B';
      if (total < 1024 * 1024) {
        return '${(total / 1024).toStringAsFixed(1)} KB';
      }
      return '${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (_) {
      return '—';
    }
  }

  Future<void> _saveServerUrl() async {
    final l10n = AppLocalizations.of(context);
    final url = _serverController.text.trim();
    setState(() => _saving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', url);
    setState(() {
      _saving = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsServerUpdated)),
      );
    }
  }

  Future<void> _signOut() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.settingsSignOutTitle),
        content: Text(l10n.settingsSignOutBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelButton)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.settingsSignOut)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await AuthService.clearSession();

    // The router shows the login page once the session is cleared.
  }

  Future<void> _clearCachedData() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.settingsClearDataTitle),
        content: Text(l10n.settingsClearDataBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelButton)),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.settingsClearButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _clearing = true);
    try {
      // 1. Delete all synced output files (Android only)
      if (!kIsWeb) {
        final docsDir = await getApplicationDocumentsDirectory();
        final outputDir = Directory('${docsDir.path}/output');
        if (await outputDir.exists()) {
          await outputDir.delete(recursive: true);
        }
      }

      // 2. Clear SQLite cache tables
      await LocalDbService.clearAll();

      // 3. Clear TPRS keyword prefs (they'll be re-fetched on next login)
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('tprs_sentence');
      await prefs.remove('tprs_question');
      await prefs.remove('tprs_answer');

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        final newSize = await _computeCacheSize();
        setState(() => _cacheSize = newSize);
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsDataCleared)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l10n.settingsErrorClearing(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  /// Run a named maintenance job; shows spinner + SnackBar feedback.
  Future<void> _runMaintenanceJob(
      String jobKey, Future<void> Function() call) async {
    if (_maintenanceRunning != null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _maintenanceRunning = jobKey);
    try {
      await call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.settingsJobStarted)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.settingsJobError(e.toString())),
        ));
      }
    } finally {
      if (mounted) setState(() => _maintenanceRunning = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(
          leading: homeButton(context), title: Text(l10n.settingsTitle)),
      body: ContentWidth(
        child: ListView(
          children: [
            _sectionHeader(l10n.settingsAppearance),
            _buildThemeChoice(l10n),
            const Divider(),

            _sectionHeader(l10n.settingsLessonPlayback),
            SwitchListTile(
              secondary: const Icon(Icons.repeat),
              title: Text(l10n.settingsAutoRepeatLesson),
              subtitle: Text(l10n.settingsAutoRepeatLessonSubtitle),
              value: _loopDefault,
              onChanged: (v) async {
                setState(() => _loopDefault = v);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('lesson_loop_default', v);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.playlist_play),
              title: Text(l10n.settingsAutoCycleVariants),
              subtitle: Text(l10n.settingsAutoCycleVariantsSubtitle),
              value: _cycleVariants,
              onChanged: (v) async {
                setState(() => _cycleVariants = v);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('lesson_cycle_variants', v);
              },
            ),
            const Divider(),

            _sectionHeader(l10n.settingsAccount),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(l10n.settingsUsernameLabel),
              subtitle: Text(_username.isEmpty ? '—' : _username),
            ),
            // In a browser the server is the site itself.
            if (!kIsWeb) _buildServerField(l10n),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n.settingsSignOut),
              subtitle: Text(l10n.settingsSignOutSubtitle),
              onTap: _signOut,
            ),
            const Divider(),

            ExpansionTile(
              leading: const Icon(Icons.build_outlined),
              title: Text(l10n.settingsAdvanced),
              shape: const Border(),
              children: [
                ..._buildMaintenance(l10n),
                const Divider(),
                if (!kIsWeb)
                  ListTile(
                    leading: const Icon(Icons.storage_outlined),
                    title: Text(l10n.settingsStorageLabel),
                    subtitle: Text(_cacheSize),
                  ),
                ListTile(
                  leading: _clearing
                      ? _spinner
                      : Icon(Icons.delete_sweep_outlined, color: error),
                  title: Text(l10n.settingsClearData,
                      style: TextStyle(color: error)),
                  subtitle: Text(l10n.settingsClearDataSubtitle),
                  onTap: _clearing ? null : _clearCachedData,
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  static const _spinner = SizedBox.square(
      dimension: 22, child: CircularProgressIndicator(strokeWidth: 2));

  Widget _buildThemeChoice(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ListenableBuilder(
          listenable: AppSettings.instance,
          builder: (_, __) => SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                  value: ThemeMode.system, label: Text(l10n.themeSystem)),
              ButtonSegment(
                  value: ThemeMode.light, label: Text(l10n.themeLight)),
              ButtonSegment(
                  value: ThemeMode.dark, label: Text(l10n.themeDark)),
            ],
            selected: {AppSettings.instance.themeMode},
            onSelectionChanged: (s) =>
                AppSettings.instance.setThemeMode(s.first),
          ),
        ),
      );

  Widget _buildServerField(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _serverController,
                decoration: InputDecoration(
                  labelText: l10n.loginServerUrl,
                  hintText: l10n.loginServerHint,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                keyboardType: TextInputType.url,
                onSubmitted: (_) => _saveServerUrl(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _saving ? null : _saveServerUrl,
              child: Text(l10n.settingsSave),
            ),
          ],
        ),
      );

  List<Widget> _buildMaintenance(AppLocalizations l10n) {
    Widget job(String key, IconData icon, String title, String subtitle,
            Future<void> Function() call) =>
        ListTile(
          leading: _maintenanceRunning == key ? _spinner : Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          onTap: _maintenanceRunning != null
              ? null
              : () => _runMaintenanceJob(key, call),
        );
    return [
      job(
          'all',
          Icons.build_circle_outlined,
          l10n.settingsFixEverything,
          l10n.settingsFixEverythingSubtitle,
          ApiService.triggerBackfillAll),
      job(
          'qa',
          Icons.translate,
          l10n.settingsFillQaTranslations,
          l10n.settingsFillQaTranslationsSubtitle,
          ApiService.triggerQaTranslationBackfill),
      job(
          'drive_mode',
          Icons.directions_car_outlined,
          l10n.driveModeSettingsButton,
          l10n.driveModeSettingsSubtitle,
          ApiService.triggerDriveModeAudioBackfill),
      job(
          'timing',
          Icons.timer_outlined,
          l10n.settingsRebuildAudioTiming,
          l10n.settingsRebuildAudioTimingSubtitle,
          () => ApiService.triggerAudioTimingBackfill(
              overwrite: _forceTimingRegen)),
      SwitchListTile(
        secondary: const Icon(Icons.replay_outlined),
        title: Text(l10n.settingsForceAudioRegen),
        subtitle: Text(l10n.settingsForceAudioRegenSubtitle),
        value: _forceTimingRegen,
        onChanged: _maintenanceRunning != null
            ? null
            : (v) => setState(() => _forceTimingRegen = v),
      ),
    ];
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
