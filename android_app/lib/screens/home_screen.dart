import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/lesson_finder.dart';
import '../services/local_db_service.dart';
import '../theme.dart';
import '../utils/lesson_info.dart';
import '../widgets/app_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _maxRecent = 5;

  Map<String, dynamic>? _homeData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Show cached data first for instant response
    if (_homeData == null) {
      final cached = await LocalDbService.getCachedHomeData();
      if (cached != null && mounted) {
        setState(() {
          _homeData = cached;
          _loading = false;
        });
      }
    }
    try {
      final data = await ApiService.getHomeData();
      await LocalDbService.saveHomeData(data);
      if (mounted) setState(() => _homeData = data);
    } catch (e) {
      debugPrint('HomeScreen: server unreachable: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Opens a full-screen page, and shows the new progress afterwards.
  Future<void> _open(String path, {Object? extra}) async {
    await context.push(path, extra: extra);
    if (mounted) _loadData();
  }

  Map<String, dynamic> get _stats =>
      _homeData?['stats'] as Map<String, dynamic>? ?? {};

  int _stat(String key) => _stats[key] as int? ?? 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      title: l10n.appTitle,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _homeData == null
              ? EmptyState(
                  icon: Icons.cloud_off,
                  message: l10n.serverUnreachableNoCache,
                  action: FilledButton.tonal(
                    onPressed: () {
                      setState(() => _loading = true);
                      _loadData();
                    },
                    child: Text(l10n.retryButton),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: _stat('total') == 0
                        ? [_buildOnboardingCard(l10n)]
                        : [
                            if (_homeData?['recommended'] != null)
                              _buildStudyCard(l10n),
                            _buildProgressCard(l10n),
                            _buildRecentLessons(l10n),
                          ],
                  ),
                ),
    );
  }

  Widget _card({Color? color, required List<Widget> children}) => Card(
        color: color,
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      );

  Widget _buildOnboardingCard(AppLocalizations l10n) => _card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        children: [
          Text(l10n.homeWelcomeTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(l10n.homeWelcomeBody),
          const SizedBox(height: 10),
          Text(l10n.homeWelcomeTip,
              style: const TextStyle(fontStyle: FontStyle.italic)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.edit_note),
            label: Text(l10n.homeGoDiary),
            onPressed: () => context.go('/diary'),
          ),
        ],
      );

  Widget _buildStudyCard(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final rec = _homeData!['recommended'] as Map<String, dynamic>;
    final title = rec['title'] as String? ?? '';
    final day = formatDay(context, rec['date'] as String?);
    return _card(
      color: scheme.primaryContainer,
      children: [
        Text(
            rec['reason'] == 'due_for_review'
                ? l10n.dueForReview
                : l10n.newLesson,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: scheme.onPrimaryContainer)),
        const SizedBox(height: 4),
        Text(title.isEmpty ? day : title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: scheme.onPrimaryContainer)),
        if (title.isNotEmpty)
          Text(day, style: TextStyle(color: scheme.onPrimaryContainer)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => _open('/review/sentences'),
              icon: const Icon(Icons.hearing),
              label: Text(l10n.homeStartReview),
            ),
            OutlinedButton.icon(
              onPressed: () => _open('/review/translation'),
              icon: const Icon(Icons.translate),
              label: Text(l10n.translationExercise),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressCard(AppLocalizations l10n) {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final total = _stat('total');
    final mastered = _stat('mastered');
    final learning = _stat('learning');
    final fresh = _stat('new');
    Widget part(int count, Color color) => count == 0
        ? const SizedBox.shrink()
        : Expanded(flex: count, child: ColoredBox(color: color));
    Widget legend(String label, int count, Color color) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 6),
            Text('$label $count'),
          ],
        );
    return _card(children: [
      Row(
        children: [
          Expanded(
            child: Text(l10n.homeProgress,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(
            onPressed: () => _open('/stats'),
            child: Text(l10n.statsTitle),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              part(mastered, colors.success),
              part(learning, scheme.primary),
              part(fresh, scheme.outlineVariant),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          legend(l10n.homeMastered, mastered, colors.success),
          legend(l10n.homeInProgress, learning, scheme.primary),
          legend(l10n.homeNew, fresh, scheme.outlineVariant),
        ],
      ),
      const SizedBox(height: 4),
      Text(l10n.sentenceCount(total),
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
    ]);
  }

  Widget _buildRecentLessons(AppLocalizations l10n) {
    final recent = (_homeData?['recent_lessons'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(l10n.homeRecentlyStudied,
              style: Theme.of(context).textTheme.titleMedium),
        ),
        if (recent.isEmpty)
          Text(l10n.homeNoLessonsStudied,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        for (final item in recent.take(_maxRecent)) _recentTile(l10n, item),
      ],
    );
  }

  Widget _recentTile(AppLocalizations l10n, Map<String, dynamic> item) {
    final title = item['title'] as String? ?? '';
    final day = formatDay(context, item['date'] as String?);
    final studied = DateTime.tryParse(item['last_reviewed'] as String? ?? '');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.play_circle_outline),
      title: Text(title.isEmpty ? day : title),
      subtitle: Text([
        if (title.isNotEmpty) day,
        if (studied != null) l10n.timeAgo(DateTime.now().difference(studied)),
      ].join('  ·  ')),
      onTap: () => _openLesson(item['date'] as String? ?? ''),
    );
  }

  Future<void> _openLesson(String date) async {
    final lesson = await findLesson(date);
    if (!mounted) return;
    if (lesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).lessonNotAvailable)));
      return;
    }
    await _open('/lessons/player', extra: lesson);
  }
}
