import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/generation_manager.dart';
import '../services/local_db_service.dart';
import '../services/sync_manager.dart';
import '../services/sync_service.dart';
import '../utils/lesson_info.dart';
import '../widgets/app_page.dart';

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  List<Map<String, dynamic>> _lessons = [];
  bool _loading = true;

  /// Lessons whose audio is on this device.
  Set<String> _downloaded = {};

  SyncPhase _syncPhase = SyncManager.instance.phase;

  @override
  void initState() {
    super.initState();
    _load();
    SyncManager.instance.addListener(_onSyncChanged);
    GenerationManager.instance.addListener(_onGenerationChanged);
  }

  @override
  void dispose() {
    SyncManager.instance.removeListener(_onSyncChanged);
    GenerationManager.instance.removeListener(_onGenerationChanged);
    super.dispose();
  }

  void _onSyncChanged() {
    final phase = SyncManager.instance.phase;
    if (phase == _syncPhase) return;
    _syncPhase = phase;
    if (phase == SyncPhase.done || phase == SyncPhase.cancelled) _refresh();
  }

  void _onGenerationChanged() {
    if (GenerationManager.instance.phase == GenerationPhase.done) _refresh();
  }

  /// Show cached data immediately, then refresh from the server.
  Future<void> _load() async {
    final cached = await LocalDbService.getLessons();
    if (!mounted) return;
    setState(() {
      _lessons = cached;
      _loading = cached.isEmpty;
    });
    _checkDownloads();
    await _refresh();
  }

  /// Returns whether the server could be reached.
  Future<bool> _refresh() async {
    try {
      final remote = await ApiService.getLessons();
      await LocalDbService.saveLessons(remote);
      if (!mounted) return true;
      setState(() {
        _lessons = remote;
        _loading = false;
      });
      _checkDownloads();
      return true;
    } catch (_) {
      if (mounted) setState(() => _loading = false);
      return false;
    }
  }

  Future<void> _onPullToRefresh() async {
    final reached = await _refresh();
    if (reached || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).serverUnreachable)));
  }

  Future<void> _checkDownloads() async {
    if (kIsWeb) return; // audio always comes from the server
    final downloaded = <String>{};
    for (final lesson in _lessons) {
      final variants = lesson['variants'] as Map<String, dynamic>? ?? {};
      for (final filename in variants.values) {
        if (await File(await SyncService.localPath('TPRS/$filename'))
            .exists()) {
          downloaded.add(lesson['base'] as String? ?? '');
          break;
        }
      }
    }
    if (mounted) setState(() => _downloaded = downloaded);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      title: l10n.navLessons,
      actions: [
        if (!kIsWeb)
          ListenableBuilder(
            listenable: SyncManager.instance,
            builder: (_, __) => IconButton(
              tooltip: l10n.syncAll,
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: SyncManager.instance.isSyncing
                  ? null
                  : SyncManager.instance.syncAll,
            ),
          ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _lessons.isEmpty
              ? EmptyState(
                  icon: Icons.headphones_outlined,
                  message: l10n.noLessons,
                  action: FilledButton(
                    onPressed: () => context.go('/diary'),
                    child: Text(l10n.homeGoDiary),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _onPullToRefresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _lessons.length,
                    itemBuilder: (_, i) => _buildTile(l10n, _lessons[i]),
                  ),
                ),
    );
  }

  Widget _buildTile(AppLocalizations l10n, Map<String, dynamic> lesson) {
    final title = lessonTitle(lesson);
    final day = formatDay(context, lessonDate(lesson));
    final srs = lesson['srs'] as Map<String, dynamic>? ?? {};
    final total = srs['total'] as int? ?? 0;
    final mastered = srs['mastered'] as int? ?? 0;
    return ListTile(
      leading: _MasteryRing(total == 0 ? 0 : mastered / total),
      title: Text(title.isEmpty ? day : title),
      subtitle: Text([
        if (title.isNotEmpty) day,
        if (total > 0) l10n.lessonsMasteredCount(mastered, total),
      ].join('  ·  ')),
      trailing: _downloaded.contains(lesson['base'])
          ? Tooltip(
              message: l10n.lessonSynced,
              child: Icon(Icons.download_done,
                  size: 20, color: Theme.of(context).colorScheme.outline))
          : null,
      onTap: () => context.push('/lessons/player', extra: lesson),
    );
  }
}

/// A play icon inside a ring that fills as sentences are mastered.
class _MasteryRing extends StatelessWidget {
  final double value;
  const _MasteryRing(this.value);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 40,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: value,
            strokeWidth: 3,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
          Icon(value == 1 ? Icons.star : Icons.play_arrow,
              color: scheme.primary),
        ],
      ),
    );
  }
}
