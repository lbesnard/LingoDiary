import 'package:flutter_test/flutter_test.dart';
import 'package:lingodiary_app/services/db_web.dart';
import 'package:lingodiary_app/services/diary_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _signIn(String username) async =>
    (await SharedPreferences.getInstance()).setString('username', username);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await _signIn('demo');
  });

  test('scores wait until they are marked as sent', () async {
    final ids = await Future.wait([
      for (var i = 1; i <= 3; i++)
        LocalDbService.saveSrsScore(date: '2026/05/01', entryIndex: i, score: 3)
    ]);
    expect(ids.toSet(), hasLength(3));
    await LocalDbService.markScoreSynced(ids[1]);
    final left = await LocalDbService.getUnsyncedScores();
    expect(left.map((s) => s['entry_index']), [1, 3]);
  });

  test('attempts keep the sentences they translate', () async {
    await LocalDbService.savePendingTrials(
        '2026-05-01', ['Je mange.'], ['Jeg spiser.']);
    final row = (await LocalDbService.getUnsyncedTrials()).single;
    expect(row['sentences'], ['Je mange.']);
    expect(row['trials'], ['Jeg spiser.']);
  });

  test('a newer review of a lesson survives the older one being sent',
      () async {
    await LocalDbService.saveLessonLastReviewed('2026-05-01', 'T1');
    await LocalDbService.saveLessonLastReviewed('2026-05-01', 'T2');
    await LocalDbService.markLessonReviewSynced('2026-05-01', 'T1');
    final rows = await LocalDbService.getUnsyncedLessonReviews();
    expect(rows.single['last_reviewed'], 'T2');
  });

  test('clearing the cache keeps input that was not sent', () async {
    await LocalDbService.queueDiaryEntry('2026-05-01', ['Je mange.']);
    await LocalDbService.saveHomeData({'stats': {}});
    await LocalDbService.clearAll();
    expect(await LocalDbService.getCachedHomeData(), isNull);
    expect(await LocalDbService.getUnsyncedDiaryEntries(), hasLength(1));
  });

  test('another account does not see the outbox or the draft', () async {
    await LocalDbService.queueDiaryEntry('2026-05-01', ['Je mange.']);
    await DiaryDraft(date: DateTime(2026, 5, 1), typing: 'Je').save();
    await _signIn('other');
    expect(await LocalDbService.getUnsyncedDiaryEntries(), isEmpty);
    expect(await DiaryDraft.load(), isNull);
  });

  test('the draft comes back, and an empty one removes it', () async {
    final date = DateTime(2026, 5, 1);
    await DiaryDraft(date: date, sentences: ['Un.'], typing: 'De').save();
    final draft = await DiaryDraft.load();
    expect(draft!.date, date);
    expect(draft.sentences, ['Un.']);
    expect(draft.typing, 'De');
    await DiaryDraft(date: date).save();
    expect(await DiaryDraft.load(), isNull);
  });
}
