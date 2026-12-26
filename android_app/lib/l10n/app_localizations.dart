import 'package:flutter/material.dart';

/// Hand-written localizations — no code generation required.
class AppLocalizations {
  final Locale locale;
  const AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const delegate = _AppLocalizationsDelegate();
  @visibleForTesting
  static Set<String> keysOf(String language) => _strings[language]!.keys.toSet();

  static const supportedLocales = [Locale('en'), Locale('fr'), Locale('es')];

  String _t(String key) =>
      (_strings[locale.languageCode] ?? _strings['en']!)[key] ??
      _strings['en']![key] ??
      key;

  /// Uses the `…One` or `…Other` text.  French counts zero as singular.
  String _plural(String key, int count) {
    final one = count == 1 || (count == 0 && locale.languageCode == 'fr');
    return _t(one ? '${key}One' : '${key}Other')
        .replaceAll('{count}', '$count');
  }

  String get appTitle => _t('appTitle');
  String get navDiary => _t('navDiary');
  String get navLessons => _t('navLessons');
  String get cancelButton => _t('cancelButton');
  String get syncAll => _t('syncAll');
  String get syncCancelled => _t('syncCancelled');
  String syncFailed(String error) => _t('syncFailed').replaceAll('{error}', error);
  String get noLessons => _t('noLessons');
  String get serverUnreachable => _t('serverUnreachable');
  String get syncThisLesson => _t('syncThisLesson');
  String get lessonSynced => _t('lessonSynced');
  String fontSizeTooltip(String size) => _t('fontSizeTooltip').replaceAll('{size}', size);
  String get loginServerUrl => _t('loginServerUrl');
  String get loginServerHint => _t('loginServerHint');
  String get loginServerRequired => _t('loginServerRequired');
  String get loginUsername => _t('loginUsername');
  String get loginUsernameRequired => _t('loginUsernameRequired');
  String get loginPassword => _t('loginPassword');
  String get loginPasswordRequired => _t('loginPasswordRequired');
  String get loginShowPassword => _t('loginShowPassword');
  String get loginHidePassword => _t('loginHidePassword');
  String get loginButton => _t('loginButton');
  String get settingsTitle => _t('settingsTitle');
  String get settingsAccount => _t('settingsAccount');
  String get settingsUsernameLabel => _t('settingsUsernameLabel');
  String get settingsSave => _t('settingsSave');
  String get settingsServerUpdated => _t('settingsServerUpdated');
  String get settingsSignOut => _t('settingsSignOut');
  String get settingsSignOutSubtitle => _t('settingsSignOutSubtitle');
  String get settingsSignOutTitle => _t('settingsSignOutTitle');
  String get settingsSignOutBody => _t('settingsSignOutBody');
  String get settingsStorageLabel => _t('settingsStorageLabel');
  String get settingsClearData => _t('settingsClearData');
  String get settingsClearDataSubtitle => _t('settingsClearDataSubtitle');
  String get settingsClearDataTitle => _t('settingsClearDataTitle');
  String get settingsClearDataBody => _t('settingsClearDataBody');
  String get settingsClearButton => _t('settingsClearButton');
  String get settingsDataCleared => _t('settingsDataCleared');
  String settingsErrorClearing(String error) => _t('settingsErrorClearing').replaceAll('{error}', error);

  // Onboarding
  String get homeWelcomeTitle => _t('homeWelcomeTitle');
  String get homeWelcomeBody => _t('homeWelcomeBody');
  String get homeWelcomeTip => _t('homeWelcomeTip');
  String get homeGoDiary => _t('homeGoDiary');

  // Help dialog
  String get helpTitle => _t('helpTitle');
  String get helpBody => _t('helpBody');
  String get helpClose => _t('helpClose');

  // Shared UI
  String get retryButton => _t('retryButton');
  String get refreshButton => _t('refreshButton');
  String get addButton => _t('addButton');
  String get editTooltip => _t('editTooltip');
  String get removeTooltip => _t('removeTooltip');
  String get confirmTooltip => _t('confirmTooltip');
  String get stopButton => _t('stopButton');
  String get playAllButton => _t('playAllButton');
  String get skipButton => _t('skipButton');
  String get refreshTooltip => _t('refreshTooltip');
  String get helpTooltip => _t('helpTooltip');
  String get settingsTooltip => _t('settingsTooltip');

  // Nav
  String get navHome => _t('navHome');
  String get navReview => _t('navReview');
  String get translationExercise => _t('translationExercise');

  // Connection
  String get serverOffline => _t('serverOffline');
  String get serverUnreachableNoCache => _t('serverUnreachableNoCache');

  // Diary
  String get diaryTypeSentenceHint => _t('diaryTypeSentenceHint');
  String get diaryAddSentenceFirst => _t('diaryAddSentenceFirst');

  // Login
  String loginConnectionError(String error) => _t('loginConnectionError').replaceAll('{error}', error);

  // Home
  String get homeProgress => _t('homeProgress');
  String get homeMastered => _t('homeMastered');
  String get homeInProgress => _t('homeInProgress');
  String get dueForReview => _t('dueForReview');
  String get newLesson => _t('newLesson');
  String get homeRecentlyStudied => _t('homeRecentlyStudied');
  String get homeNoLessonsStudied => _t('homeNoLessonsStudied');

  // Lessons
  String lessonsMasteredCount(int mastered, int total) => _t('lessonsMasteredCount').replaceAll('{mastered}', '$mastered').replaceAll('{total}', '$total');

  // Review (sentences_screen / native_first_sentences_screen)
  String get sentenceReviewTitle => _t('sentenceReviewTitle');
  String get translationExerciseTitle => _t('translationExerciseTitle');
  String get offlineShowingCached => _t('offlineShowingCached');
  String get offlineLoadNewSentences => _t('offlineLoadNewSentences');
  String get audioUnavailable => _t('audioUnavailable');
  String get allCaughtUp => _t('allCaughtUp');
  String get noSentencesDue => _t('noSentencesDue');
  String showQa(int count) => _t('showQa').replaceAll('{count}', '$count');
  String get hideQa => _t('hideQa');
  String get howWellDidYouRemember => _t('howWellDidYouRemember');
  String get scoreSavedWillSync => _t('scoreSavedWillSync');
  String get translationAttemptLabel => _t('translationAttemptLabel');
  String get translateNowButton => _t('translateNowButton');
  String get translationAttemptTitle => _t('translationAttemptTitle');
  String get saveAttemptsButton => _t('saveAttemptsButton');
  String get translationAttemptSaved => _t('translationAttemptSaved');
  String get translationAttemptSavedLocally => _t('translationAttemptSavedLocally');
  String get fontSizeSmall => _t('fontSizeSmall');
  String get fontSizeNormal => _t('fontSizeNormal');
  String get fontSizeLarge => _t('fontSizeLarge');
  String get fontSizeExtraLarge => _t('fontSizeExtraLarge');

  // Player
  String get previousBlock => _t('previousBlock');
  String get nextBlock => _t('nextBlock');
  String get audioNotDownloaded => _t('audioNotDownloaded');
  String get downloadingAudioWait => _t('downloadingAudioWait');
  String get contentNotAvailable => _t('contentNotAvailable');
  String markedScore(String score) => _t('markedScore').replaceAll('{score}', score);
  String markedScoreWithInterval(String score, int days) => _t('markedScoreWithInterval').replaceAll('{score}', score).replaceAll('{days}', '$days');

  // Drive Mode
  String get driveModeTooltip => _t('driveModeTooltip');
  String get driveModeGenerateTitle => _t('driveModeGenerateTitle');
  String get driveModeGenerateBody => _t('driveModeGenerateBody');
  String get driveModeGenerateConfirm => _t('driveModeGenerateConfirm');
  String get driveModeOfflineError => _t('driveModeOfflineError');
  String driveModeBlockOf(int current, int total) =>
      _t('driveModeBlockOf').replaceAll('{current}', '$current').replaceAll('{total}', '$total');
  String get driveModeSettingsButton => _t('driveModeSettingsButton');
  String get driveModeAudioPending => _t('driveModeAudioPending');
  String get driveModeConfigMissing => _t('driveModeConfigMissing');

  // Settings (new)
  String get settingsLessonPlayback => _t('settingsLessonPlayback');
  String get settingsAutoRepeatLesson => _t('settingsAutoRepeatLesson');
  String get settingsAutoRepeatLessonSubtitle => _t('settingsAutoRepeatLessonSubtitle');
  String get settingsAutoCycleVariants => _t('settingsAutoCycleVariants');
  String get settingsAutoCycleVariantsSubtitle => _t('settingsAutoCycleVariantsSubtitle');
  String get settingsFixEverything => _t('settingsFixEverything');
  String get settingsFixEverythingSubtitle => _t('settingsFixEverythingSubtitle');
  String get settingsFillQaTranslations => _t('settingsFillQaTranslations');
  String get settingsFillQaTranslationsSubtitle => _t('settingsFillQaTranslationsSubtitle');
  String get settingsRebuildAudioTiming => _t('settingsRebuildAudioTiming');
  String get settingsRebuildAudioTimingSubtitle => _t('settingsRebuildAudioTimingSubtitle');
  String get settingsForceAudioRegen => _t('settingsForceAudioRegen');
  String get settingsForceAudioRegenSubtitle => _t('settingsForceAudioRegenSubtitle');
  String get settingsJobStarted => _t('settingsJobStarted');
  String settingsJobError(String error) => _t('settingsJobError').replaceAll('{error}', error);

  // Stats
  String get statsTitle => _t('statsTitle');
  String get dayStreak => _t('dayStreak');
  String reviewedToday(int count) => _t('reviewedToday').replaceAll('{count}', '$count');
  String get noReviewsToday => _t('noReviewsToday');
  String get statsOverview => _t('statsOverview');
  String get statsTotalReviews => _t('statsTotalReviews');
  String get statsReviewedTodayLabel => _t('statsReviewedTodayLabel');
  String get statsNoScores => _t('statsNoScores');
  String get statsScoreDistribution => _t('statsScoreDistribution');

  String get today => _t('today');
  String get closeButton => _t('closeButton');
  String get playButton => _t('playButton');
  String get pauseButton => _t('pauseButton');
  String get discardButton => _t('discardButton');
  String get textSize => _t('textSize');
  String get showAnswer => _t('showAnswer');
  String get back10Seconds => _t('back10Seconds');
  String get forward10Seconds => _t('forward10Seconds');
  String get repeatOff => _t('repeatOff');
  String get repeatBlock => _t('repeatBlock');
  String get repeatLesson => _t('repeatLesson');
  String get restartLesson => _t('restartLesson');
  String get showDiaryText => _t('showDiaryText');
  String get listenToLesson => _t('listenToLesson');
  String get noLessonYet => _t('noLessonYet');
  String get lessonNotAvailable => _t('lessonNotAvailable');
  String get dayNotAvailable => _t('dayNotAvailable');
  String get syncPreparing => _t('syncPreparing');
  String syncDownloading(int current, int total) => _t('syncDownloading').replaceAll('{current}', '$current').replaceAll('{total}', '$total');
  String get syncCachingText => _t('syncCachingText');
  String get generationRunning => _t('generationRunning');
  String get generationDone => _t('generationDone');
  String get generationFailed => _t('generationFailed');
  String get generationUnavailable => _t('generationUnavailable');
  String get generationDetails => _t('generationDetails');
  String get diaryNewEntry => _t('diaryNewEntry');
  String get diaryHint => _t('diaryHint');
  String get diarySaveAndCreate => _t('diarySaveAndCreate');
  String get diaryPastDays => _t('diaryPastDays');
  String get diaryCreateMissing => _t('diaryCreateMissing');
  String get diarySavedOffline => _t('diarySavedOffline');
  String diaryNotSaved(String error) => _t('diaryNotSaved').replaceAll('{error}', error);
  String get discardAttemptsQuestion => _t('discardAttemptsQuestion');
  String get sentenceReviewSubtitle => _t('sentenceReviewSubtitle');
  String get translationExerciseSubtitle => _t('translationExerciseSubtitle');
  String get statsSubtitle => _t('statsSubtitle');
  String get statsUnavailable => _t('statsUnavailable');
  String get homeNew => _t('homeNew');
  String get homeStartReview => _t('homeStartReview');
  String intervalDays(int count) => _t('intervalDays').replaceAll('{count}', '$count');
  String get scoreRejected => _t('scoreRejected');
  String get downloadReviewAudio => _t('downloadReviewAudio');
  String get settingsAppearance => _t('settingsAppearance');
  String get settingsAdvanced => _t('settingsAdvanced');
  String get themeSystem => _t('themeSystem');
  String get themeLight => _t('themeLight');
  String get themeDark => _t('themeDark');
  String get driveModeGenerating => _t('driveModeGenerating');
  String get driveModeSettingsSubtitle => _t('driveModeSettingsSubtitle');
  String syncedFiles(int count) => _plural('syncedFiles', count);
  String syncedAudioCount(int count) => _plural('syncedAudio', count);
  String diaryEntrySaved(int count) => _plural('diaryEntrySaved', count);
  String sentenceCount(int count) => _plural('sentenceCount', count);

  /// The name of a lesson variant as the API spells it, e.g. `Enhanced`.
  String variantName(String variant) {
    final key = 'variant$variant';
    return _strings['en']!.containsKey(key) ? _t(key) : variant;
  }

  /// `new`, `learning` or `mastered`.
  String reviewStatus(String status) => switch (status) {
        'learning' => _t('statusLearning'),
        'mastered' => _t('statusMastered'),
        _ => _t('statusNew'),
      };

  /// The name of an SM-2 score: 0, 2, 3 or 5.
  String scoreLabel(int score) => switch (score) {
        0 => _t('scoreAgain'),
        2 => _t('scoreHard'),
        3 => _t('scoreGood'),
        _ => _t('scoreEasy'),
      };

  String timeAgo(Duration age) {
    final (key, count) = age.inDays > 0
        ? ('timeAgoDays', age.inDays)
        : age.inHours > 0
            ? ('timeAgoHours', age.inHours)
            : age.inMinutes > 0
                ? ('timeAgoMinutes', age.inMinutes)
                : ('timeAgoJustNow', 0);
    return _t(key).replaceAll('{count}', '$count');
  }

  static const Map<String, Map<String, String>> _strings = {
    'en': {
      'appTitle': 'LingoDiary',
      'navDiary': 'Diary',
      'navLessons': 'Lessons',
      'cancelButton': 'Cancel',
      'syncAll': 'Download all lessons',
      'syncCancelled': 'Download cancelled.',
      'syncFailed': 'Download failed: {error}',
      'noLessons': 'No lessons yet. Write in your diary to create the first one.',
      'serverUnreachable': 'Server unreachable \u2014 showing cached lessons',
      'syncThisLesson': 'Download this lesson',
      'lessonSynced': 'On this device',
      'fontSizeTooltip': 'Font size ({size})',
      'loginServerUrl': 'Server URL',
      'loginServerHint': 'http://192.168.1.x:8084',
      'loginServerRequired': 'Enter the server URL',
      'loginUsername': 'Username',
      'loginUsernameRequired': 'Enter username',
      'loginPassword': 'Password',
      'loginPasswordRequired': 'Enter password',
      'loginShowPassword': 'Show password',
      'loginHidePassword': 'Hide password',
      'loginButton': 'Login',
      'settingsTitle': 'Settings',
      'settingsAccount': 'Account',
      'settingsUsernameLabel': 'Username',
      'settingsSave': 'Save',
      'settingsServerUpdated': 'Server URL updated',
      'settingsSignOut': 'Sign out',
      'settingsSignOutSubtitle': 'Keeps all cached data on this device',
      'settingsSignOutTitle': 'Sign out',
      'settingsSignOutBody': 'Your locally cached lessons and diary data will be kept.\n\nSign out?',
      'settingsStorageLabel': 'Cache size',
      'settingsClearData': 'Clear all cached data',
      'settingsClearDataSubtitle': 'Deletes the lessons and texts stored here. Input that is not sent yet is kept.',
      'settingsClearDataTitle': 'Clear all cached data',
      'settingsClearDataBody': 'This will delete all downloaded lesson files (audio + text) and the local database cache.\n\nYou will remain signed in and can sync again from the server.\n\nThis cannot be undone. Continue?',
      'settingsClearButton': 'Clear',
      'settingsDataCleared': 'All cached data cleared.',
      'settingsErrorClearing': 'Error clearing data: {error}',
      // Onboarding
      'homeWelcomeTitle': 'Get started',
      'homeWelcomeBody': 'Write a few sentences about your day, then tap Save and create lesson. The app translates them and creates audio lessons in TPRS style.',
      'homeWelcomeTip': 'Tip: simple sentences work best. "I went to the market. I bought bread." The app does the rest.',
      'homeGoDiary': 'Write in your diary',
      // Help
      'helpTitle': 'How it works',
      'helpBody': '1. In Diary, write a few sentences about your day in your own language and tap Save and create lesson. The server translates them and records audio with questions and answers.\n\n2. In Lessons, listen. Each sentence is highlighted as it plays. Tap a sentence to see its translation.\n\n3. In Review, recall each sentence, show the answer, then score yourself. The score decides when the sentence comes back.',
      'helpClose': 'Got it',
      'retryButton': 'Retry',
      'refreshButton': 'Refresh',
      'addButton': 'Add',
      'editTooltip': 'Edit',
      'removeTooltip': 'Remove',
      'confirmTooltip': 'Confirm',
      'stopButton': 'Stop',
      'playAllButton': 'Play all',
      'skipButton': 'Skip',
      'refreshTooltip': 'Refresh',
      'helpTooltip': 'Help',
      'settingsTooltip': 'Settings',
      'navHome': 'Home',
      'navReview': 'Review',
      'translationExercise': 'Translation Exercise',
      'serverOffline': 'Server offline',
      'serverUnreachableNoCache': 'Server unreachable — no cached data.',
      'diaryTypeSentenceHint': 'Type a sentence…',
      'diaryAddSentenceFirst': 'Add at least one sentence first.',
      'loginConnectionError': 'Error: {error}\n\nCheck the server URL is correct and the server is reachable.',
      'homeProgress': 'Progress',
      'homeMastered': 'Mastered',
      'homeInProgress': 'In progress',
      'dueForReview': 'Due for review',
      'newLesson': 'New lesson',
      'homeRecentlyStudied': 'Recently Studied',
      'homeNoLessonsStudied': 'No lessons studied yet.',
      'timeAgoJustNow': 'Just now',
      'timeAgoDays': '{count}d ago',
      'timeAgoHours': '{count}h ago',
      'timeAgoMinutes': '{count}m ago',
      'lessonsMasteredCount': '{mastered}/{total} mastered',
      'sentenceReviewTitle': 'Sentence Review',
      'translationExerciseTitle': 'Translation Exercise',
      'offlineShowingCached': 'Offline. Your scores are sent when the server can be reached.',
      'offlineLoadNewSentences': 'Offline. Connect to the server to load sentences to review.',
      'audioUnavailable': 'Audio unavailable',
      'allCaughtUp': 'All caught up!',
      'noSentencesDue': 'No sentences due for review right now.',
      'showQa': 'Show Q&A ({count} pairs)',
      'hideQa': 'Hide Q&A',
      'howWellDidYouRemember': 'How well did you remember?',
      'scoreAgain': 'Again',
      'scoreHard': 'Hard',
      'scoreGood': 'Good',
      'scoreEasy': 'Easy',
      'scoreSavedWillSync': 'Score saved (will sync when online)',
      'translationAttemptLabel': 'Your translation',
      'translateNowButton': 'Translate it yourself meanwhile',
      'translationAttemptTitle': 'Your translation',
      'saveAttemptsButton': 'Save',
      'translationAttemptSaved': 'Translations saved.',
      'translationAttemptSavedLocally': 'Saved on this device. They are sent when the server can be reached.',
      'fontSizeSmall': 'Small',
      'fontSizeNormal': 'Normal',
      'fontSizeLarge': 'Large',
      'fontSizeExtraLarge': 'Extra Large',
      'previousBlock': 'Previous block',
      'nextBlock': 'Next block',
      'audioNotDownloaded': 'The audio is not on this device yet.',
      'downloadingAudioWait': 'Downloading audio… please wait',
      'contentNotAvailable': 'The text of this lesson is not available offline.',
      'markedScore': 'Marked {score}',
      'markedScoreWithInterval': 'Marked {score} — next in {days} days',
      'settingsLessonPlayback': 'Lesson playback',
      'settingsAutoRepeatLesson': 'Auto-repeat lesson',
      'settingsAutoRepeatLessonSubtitle': 'Start each lesson with the repeat loop enabled by default',
      'settingsAutoCycleVariants': 'Continue with the next variant',
      'settingsAutoCycleVariantsSubtitle': 'When a variant finishes, automatically play the next one: Original → Enhanced → Present → Future, then stop',
      'settingsFixEverything': 'Fix everything',
      'settingsFixEverythingSubtitle': 'Sync diary, fill missing Q&A and rebuild audio timing in one go',
      'settingsFillQaTranslations': 'Fill missing Q&A translations',
      'settingsFillQaTranslationsSubtitle': 'Generates Q&A pairs not yet translated into your study language',
      'settingsRebuildAudioTiming': 'Rebuild audio timing',
      'settingsRebuildAudioTimingSubtitle': 'Recomputes sentence-highlight sync for all lessons',
      'settingsForceAudioRegen': 'Force audio re-generation',
      'settingsForceAudioRegenSubtitle': 'Re-runs TTS for every lesson (slow). Leave off to only recompute timing from existing files.',
      'settingsJobStarted': 'Started — this may take several minutes',
      'settingsJobError': 'Error: {error}',
      'statsTitle': 'Stats & Streak',
      'dayStreak': 'day streak',
      'reviewedToday': '✓ {count} reviewed today',
      'noReviewsToday': 'No reviews yet today',
      'statsOverview': 'Overview',
      'statsTotalReviews': 'Total reviews',
      'statsReviewedTodayLabel': 'Reviewed today',
      'statsNoScores': 'No scores recorded yet.',
      'statsScoreDistribution': 'Score distribution',
      'driveModeTooltip': 'Drive Mode',
      'driveModeGenerateTitle': 'Generate Drive Mode audio?',
      'driveModeGenerateBody': 'Input Language audio for this lesson is not yet available on the server. Generate it now?',
      'driveModeGenerateConfirm': 'Generate',
      'driveModeOfflineError': 'Drive Mode audio not available offline. Connect to sync.',
      'driveModeBlockOf': 'Block {current} of {total}',
      'driveModeSettingsButton': 'Generate Drive Mode audio (all lessons)',
      'driveModeAudioPending': 'Input audio pending',
      'driveModeConfigMissing': 'Drive Mode requires input_voice in server config',
      'today': 'Today',
      'closeButton': 'Close',
      'playButton': 'Play',
      'pauseButton': 'Pause',
      'discardButton': 'Discard',
      'textSize': 'Text size',
      'showAnswer': 'Show answer',
      'back10Seconds': 'Back 10 seconds',
      'forward10Seconds': 'Forward 10 seconds',
      'repeatOff': 'Repeat: off',
      'repeatBlock': 'Repeat: this block',
      'repeatLesson': 'Repeat: whole lesson',
      'restartLesson': 'Restart lesson',
      'showDiaryText': 'Show the diary text',
      'variantOriginal': 'Original',
      'variantEnhanced': 'Enhanced',
      'variantPresent': 'Present',
      'variantFuture': 'Future',
      'listenToLesson': 'Listen to the lesson',
      'noLessonYet': 'No lesson yet',
      'lessonNotAvailable': 'This lesson is not available right now.',
      'dayNotAvailable': 'This day could not be loaded. Check the connection to the server.',
      'syncPreparing': 'Preparing the download…',
      'syncDownloading': 'Downloading {current} of {total}…',
      'syncCachingText': 'Downloading the lesson texts…',
      'syncedFilesOne': '1 new file downloaded',
      'syncedFilesOther': '{count} new files downloaded',
      'syncedAudioOne': 'Audio ready for 1 sentence',
      'syncedAudioOther': 'Audio ready for {count} sentences',
      'generationRunning': 'Creating your lesson. You can keep using the app.',
      'generationDone': 'Your lesson is ready.',
      'generationFailed': 'The lesson could not be created. Your sentences are saved.',
      'generationUnavailable': 'The server did not confirm the lesson. Try “Create missing lessons” in Diary later.',
      'generationDetails': 'Details',
      'diaryNewEntry': 'New entry',
      'diaryHint': 'Write one sentence at a time. What you type is kept until you save it.',
      'diarySaveAndCreate': 'Save and create lesson',
      'diaryPastDays': 'Past days',
      'diaryCreateMissing': 'Create missing lessons',
      'diaryEntrySavedOne': '1 sentence saved.',
      'diaryEntrySavedOther': '{count} sentences saved.',
      'diarySavedOffline': 'Saved on this device. It is sent, and the lesson created, once the server can be reached.',
      'diaryNotSaved': 'Not saved: {error}',
      'discardAttemptsQuestion': 'Leave without saving your translations?',
      'sentenceCountOne': '1 sentence',
      'sentenceCountOther': '{count} sentences',
      'sentenceReviewSubtitle': 'Hear a sentence and recall what it means',
      'translationExerciseSubtitle': 'Read your own sentence and translate it',
      'statsSubtitle': 'Your streak and your scores',
      'statsUnavailable': 'Statistics need a connection to an up-to-date server.',
      'statusNew': 'new',
      'statusLearning': 'in progress',
      'statusMastered': 'mastered',
      'homeNew': 'New',
      'homeStartReview': 'Start review',
      'intervalDays': '{count} d',
      'scoreRejected': 'Score not saved: this sentence is no longer on the server.',
      'downloadReviewAudio': 'Download audio for this review',
      'settingsAppearance': 'Appearance',
      'settingsAdvanced': 'Advanced',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'driveModeGenerating': 'Creating Drive Mode audio…',
      'driveModeSettingsSubtitle': 'Records your own sentences too, for hands-free listening',
    },
    'fr': {
      'appTitle': 'LingoDiary',
      'navDiary': 'Journal',
      'navLessons': 'Le\u00e7ons',
      'cancelButton': 'Annuler',
      'syncAll': 'Télécharger toutes les leçons',
      'syncCancelled': 'Téléchargement annulé.',
      'syncFailed': 'Échec du téléchargement : {error}',
      'noLessons': 'Aucune leçon pour l’instant. Écrivez dans votre journal pour créer la première.',
      'serverUnreachable': 'Serveur inaccessible \u2014 affichage du cache',
      'syncThisLesson': 'Télécharger cette leçon',
      'lessonSynced': 'Sur cet appareil',
      'fontSizeTooltip': 'Taille police ({size})',
      'loginServerUrl': 'URL du serveur',
      'loginServerHint': 'http://192.168.1.x:8084',
      'loginServerRequired': "Entrez l'URL du serveur",
      'loginUsername': "Nom d'utilisateur",
      'loginUsernameRequired': "Entrez le nom d'utilisateur",
      'loginPassword': 'Mot de passe',
      'loginPasswordRequired': 'Entrez le mot de passe',
      'loginShowPassword': 'Afficher le mot de passe',
      'loginHidePassword': 'Masquer le mot de passe',
      'loginButton': 'Connexion',
      'settingsTitle': 'Param\u00e8tres',
      'settingsAccount': 'Compte',
      'settingsUsernameLabel': "Nom d'utilisateur",
      'settingsSave': 'Enregistrer',
      'settingsServerUpdated': 'URL du serveur mise \u00e0 jour',
      'settingsSignOut': 'Se d\u00e9connecter',
      'settingsSignOutSubtitle': 'Conserve toutes les donn\u00e9es en cache',
      'settingsSignOutTitle': 'Se d\u00e9connecter',
      'settingsSignOutBody': 'Vos le\u00e7ons et journal en cache seront conserv\u00e9s.\n\nSe d\u00e9connecter\u00a0?',
      'settingsStorageLabel': 'Taille du cache',
      'settingsClearData': 'Effacer toutes les donn\u00e9es',
      'settingsClearDataSubtitle': 'Supprime les leçons et textes stockés ici. Ce qui n’est pas encore envoyé est conservé.',
      'settingsClearDataTitle': 'Effacer toutes les donn\u00e9es',
      'settingsClearDataBody': 'Cela supprimera tous les fichiers de le\u00e7ons t\u00e9l\u00e9charg\u00e9s (audio + texte) et le cache de la base de donn\u00e9es locale.\n\nVous resterez connect\u00e9 et pourrez re-synchroniser depuis le serveur.\n\nCette action est irr\u00e9versible. Continuer\u00a0?',
      'settingsClearButton': 'Effacer',
      'settingsDataCleared': 'Toutes les donn\u00e9es en cache ont \u00e9t\u00e9 effac\u00e9es.',
      'settingsErrorClearing': 'Erreur lors de la suppression\u00a0: {error}',
      // Onboarding
      'homeWelcomeTitle': 'Commencer',
      'homeWelcomeBody': 'Écrivez quelques phrases sur votre journée, puis appuyez sur Enregistrer et créer la leçon. L’application les traduit et crée des leçons audio en style TPRS.',
      'homeWelcomeTip': 'Astuce\u00a0: les phrases simples fonctionnent le mieux. \u00ab\u00a0Je suis all\u00e9 au march\u00e9. J\u2019ai achet\u00e9 du pain.\u00a0\u00bb L\u2019application fait le reste.',
      'homeGoDiary': 'Écrire dans le journal',
      // Help
      'helpTitle': 'Comment \u00e7a marche',
      'helpBody': '1. Dans Journal, écrivez quelques phrases sur votre journée dans votre langue, puis appuyez sur Enregistrer et créer la leçon. Le serveur les traduit et enregistre l’audio avec des questions et des réponses.\n\n2. Dans Leçons, écoutez. Chaque phrase est mise en évidence pendant la lecture. Appuyez sur une phrase pour voir sa traduction.\n\n3. Dans Révision, retrouvez chaque phrase, affichez la réponse, puis notez-vous. Le score détermine quand la phrase reviendra.',
      'helpClose': 'Compris',
      'retryButton': 'Réessayer',
      'refreshButton': 'Actualiser',
      'addButton': 'Ajouter',
      'editTooltip': 'Modifier',
      'removeTooltip': 'Supprimer',
      'confirmTooltip': 'Confirmer',
      'stopButton': 'Arrêter',
      'playAllButton': 'Tout lire',
      'skipButton': 'Passer',
      'refreshTooltip': 'Actualiser',
      'helpTooltip': 'Aide',
      'settingsTooltip': 'Paramètres',
      'navHome': 'Accueil',
      'navReview': 'Révision',
      'translationExercise': 'Exercice de traduction',
      'serverOffline': 'Serveur hors ligne',
      'serverUnreachableNoCache': 'Serveur inaccessible — aucune donnée en cache.',
      'diaryTypeSentenceHint': 'Écrivez une phrase…',
      'diaryAddSentenceFirst': 'Ajoutez au moins une phrase d’abord.',
      'loginConnectionError': 'Erreur : {error}\n\nVérifiez que l’URL du serveur est correcte et que le serveur est accessible.',
      'homeProgress': 'Progression',
      'homeMastered': 'Maîtrisé',
      'homeInProgress': 'En cours',
      'dueForReview': 'À réviser',
      'newLesson': 'Nouvelle leçon',
      'homeRecentlyStudied': 'Récemment étudié',
      'homeNoLessonsStudied': 'Aucune leçon étudiée pour l’instant.',
      'timeAgoJustNow': 'À l’instant',
      'timeAgoDays': 'il y a {count} j',
      'timeAgoHours': 'il y a {count} h',
      'timeAgoMinutes': 'il y a {count} min',
      'lessonsMasteredCount': '{mastered}/{total} maîtrisé(s)',
      'sentenceReviewTitle': 'Révision de phrases',
      'translationExerciseTitle': 'Exercice de traduction',
      'offlineShowingCached': 'Hors ligne. Vos scores seront envoyés dès que le serveur sera accessible.',
      'offlineLoadNewSentences': 'Hors ligne. Connectez-vous au serveur pour charger des phrases à réviser.',
      'audioUnavailable': 'Audio non disponible',
      'allCaughtUp': 'Tout à jour !',
      'noSentencesDue': 'Aucune phrase à réviser pour l’instant.',
      'showQa': 'Afficher Q&R ({count} paires)',
      'hideQa': 'Masquer Q&R',
      'howWellDidYouRemember': 'Dans quelle mesure vous en souvenez-vous ?',
      'scoreAgain': 'Encore',
      'scoreHard': 'Difficile',
      'scoreGood': 'Bien',
      'scoreEasy': 'Facile',
      'scoreSavedWillSync': 'Score enregistré (sera synchronisé quand connecté)',
      'translationAttemptLabel': 'Votre traduction',
      'translateNowButton': 'La traduire vous-même en attendant',
      'translationAttemptTitle': 'Votre traduction',
      'saveAttemptsButton': 'Enregistrer',
      'translationAttemptSaved': 'Traductions enregistrées.',
      'translationAttemptSavedLocally': 'Enregistrées sur cet appareil. Elles seront envoyées dès que le serveur sera accessible.',
      'fontSizeSmall': 'Petit',
      'fontSizeNormal': 'Normal',
      'fontSizeLarge': 'Grand',
      'fontSizeExtraLarge': 'Très grand',
      'previousBlock': 'Bloc précédent',
      'nextBlock': 'Bloc suivant',
      'audioNotDownloaded': 'L’audio n’est pas encore sur cet appareil.',
      'downloadingAudioWait': 'Téléchargement de l’audio… veuillez patienter',
      'contentNotAvailable': 'Le texte de cette leçon n’est pas disponible hors ligne.',
      'markedScore': 'Noté {score}',
      'markedScoreWithInterval': 'Noté {score} — suivant dans {days} jours',
      'settingsLessonPlayback': 'Lecture des leçons',
      'settingsAutoRepeatLesson': 'Répétition automatique',
      'settingsAutoRepeatLessonSubtitle': 'Commencer chaque leçon avec la boucle de répétition activée par défaut',
      'settingsAutoCycleVariants': 'Enchaîner les variantes',
      'settingsAutoCycleVariantsSubtitle': 'Quand une variante se termine, passer automatiquement à la suivante : Original → Amélioré → Présent → Futur, puis s’arrêter',
      'settingsFixEverything': 'Tout corriger',
      'settingsFixEverythingSubtitle': 'Synchroniser le journal, remplir les Q&R manquants et reconstruire le timing audio en une fois',
      'settingsFillQaTranslations': 'Remplir les traductions Q&R manquantes',
      'settingsFillQaTranslationsSubtitle': 'Génère les paires Q&R non encore traduites dans votre langue d’étude',
      'settingsRebuildAudioTiming': 'Reconstruire le timing audio',
      'settingsRebuildAudioTimingSubtitle': 'Recalcule la synchronisation des sous-titres pour toutes les leçons',
      'settingsForceAudioRegen': 'Forcer la re-génération audio',
      'settingsForceAudioRegenSubtitle': 'Relance la TTS pour chaque leçon (lent). Désactivez pour ne recalculer que le timing depuis les fichiers existants.',
      'settingsJobStarted': 'Démarré — cela peut prendre plusieurs minutes',
      'settingsJobError': 'Erreur : {error}',
      'statsTitle': 'Stats & Série',
      'dayStreak': 'jour(s) de série',
      'reviewedToday': '✓ {count} révisé(s) aujourd’hui',
      'noReviewsToday': 'Aucune révision aujourd’hui',
      'statsOverview': 'Aperçu',
      'statsTotalReviews': 'Total des révisions',
      'statsReviewedTodayLabel': 'Révisé aujourd’hui',
      'statsNoScores': 'Aucun score enregistré pour l’instant.',
      'statsScoreDistribution': 'Distribution des scores',
      'driveModeTooltip': 'Mode conduite',
      'driveModeGenerateTitle': 'Générer l\'audio du mode conduite\u00a0?',
      'driveModeGenerateBody': 'L\'audio en langue native n\'est pas encore disponible. Le générer maintenant\u00a0?',
      'driveModeGenerateConfirm': 'Générer',
      'driveModeOfflineError': 'Audio du mode conduite non disponible hors ligne.',
      'driveModeBlockOf': 'Bloc {current} sur {total}',
      'driveModeSettingsButton': 'Générer l\'audio du mode conduite (toutes leçons)',
      'driveModeAudioPending': 'Audio natif en attente',
      'driveModeConfigMissing': 'Le mode conduite nécessite input_voice dans la config',
      'today': 'Aujourd’hui',
      'closeButton': 'Fermer',
      'playButton': 'Lire',
      'pauseButton': 'Pause',
      'discardButton': 'Abandonner',
      'textSize': 'Taille du texte',
      'showAnswer': 'Afficher la réponse',
      'back10Seconds': 'Reculer de 10 secondes',
      'forward10Seconds': 'Avancer de 10 secondes',
      'repeatOff': 'Répétition : désactivée',
      'repeatBlock': 'Répétition : ce bloc',
      'repeatLesson': 'Répétition : toute la leçon',
      'restartLesson': 'Recommencer la leçon',
      'showDiaryText': 'Afficher le texte du journal',
      'variantOriginal': 'Original',
      'variantEnhanced': 'Amélioré',
      'variantPresent': 'Présent',
      'variantFuture': 'Futur',
      'listenToLesson': 'Écouter la leçon',
      'noLessonYet': 'Pas encore de leçon',
      'lessonNotAvailable': 'Cette leçon n’est pas disponible pour le moment.',
      'dayNotAvailable': 'Impossible de charger cette journée. Vérifiez la connexion au serveur.',
      'syncPreparing': 'Préparation du téléchargement…',
      'syncDownloading': 'Téléchargement {current} sur {total}…',
      'syncCachingText': 'Téléchargement des textes…',
      'syncedFilesOne': '1 nouveau fichier téléchargé',
      'syncedFilesOther': '{count} nouveaux fichiers téléchargés',
      'syncedAudioOne': 'Audio prêt pour 1 phrase',
      'syncedAudioOther': 'Audio prêt pour {count} phrases',
      'generationRunning': 'Création de votre leçon. Vous pouvez continuer à utiliser l’application.',
      'generationDone': 'Votre leçon est prête.',
      'generationFailed': 'La leçon n’a pas pu être créée. Vos phrases sont enregistrées.',
      'generationUnavailable': 'Le serveur n’a pas confirmé la leçon. Réessayez plus tard avec « Créer les leçons manquantes » dans Journal.',
      'generationDetails': 'Détails',
      'diaryNewEntry': 'Nouvelle entrée',
      'diaryHint': 'Écrivez une phrase à la fois. Votre texte est conservé jusqu’à l’enregistrement.',
      'diarySaveAndCreate': 'Enregistrer et créer la leçon',
      'diaryPastDays': 'Jours précédents',
      'diaryCreateMissing': 'Créer les leçons manquantes',
      'diaryEntrySavedOne': '1 phrase enregistrée.',
      'diaryEntrySavedOther': '{count} phrases enregistrées.',
      'diarySavedOffline': 'Enregistré sur cet appareil. L’envoi et la création de la leçon se feront dès que le serveur sera accessible.',
      'diaryNotSaved': 'Non enregistré : {error}',
      'discardAttemptsQuestion': 'Quitter sans enregistrer vos traductions ?',
      'sentenceCountOne': '1 phrase',
      'sentenceCountOther': '{count} phrases',
      'sentenceReviewSubtitle': 'Écoutez une phrase et retrouvez son sens',
      'translationExerciseSubtitle': 'Lisez votre propre phrase et traduisez-la',
      'statsSubtitle': 'Votre série et vos scores',
      'statsUnavailable': 'Les statistiques nécessitent une connexion à un serveur à jour.',
      'statusNew': 'nouvelle',
      'statusLearning': 'en cours',
      'statusMastered': 'maîtrisée',
      'homeNew': 'Nouveau',
      'homeStartReview': 'Commencer la révision',
      'intervalDays': '{count} j',
      'scoreRejected': 'Score non enregistré : cette phrase n’est plus sur le serveur.',
      'downloadReviewAudio': 'Télécharger l’audio de cette révision',
      'settingsAppearance': 'Apparence',
      'settingsAdvanced': 'Avancé',
      'themeSystem': 'Système',
      'themeLight': 'Clair',
      'themeDark': 'Sombre',
      'driveModeGenerating': 'Création de l’audio du mode conduite…',
      'driveModeSettingsSubtitle': 'Enregistre aussi vos propres phrases, pour une écoute mains libres',
    },
    'es': {
      'appTitle': 'LingoDiary',
      'navDiary': 'Diario',
      'navLessons': 'Lecciones',
      'cancelButton': 'Cancelar',
      'syncAll': 'Descargar todas las lecciones',
      'syncCancelled': 'Descarga cancelada.',
      'syncFailed': 'Error al descargar: {error}',
      'noLessons': 'Aún no hay lecciones. Escribe en tu diario para crear la primera.',
      'serverUnreachable': 'Servidor no disponible \u2014 mostrando cach\u00e9',
      'syncThisLesson': 'Descargar esta lección',
      'lessonSynced': 'En este dispositivo',
      'fontSizeTooltip': 'Tama\u00f1o de fuente ({size})',
      'loginServerUrl': 'URL del servidor',
      'loginServerHint': 'http://192.168.1.x:8084',
      'loginServerRequired': 'Introduce la URL del servidor',
      'loginUsername': 'Usuario',
      'loginUsernameRequired': 'Introduce el nombre de usuario',
      'loginPassword': 'Contrase\u00f1a',
      'loginPasswordRequired': 'Introduce la contrase\u00f1a',
      'loginShowPassword': 'Mostrar la contrase\u00f1a',
      'loginHidePassword': 'Ocultar la contrase\u00f1a',
      'loginButton': 'Iniciar sesi\u00f3n',
      'settingsTitle': 'Ajustes',
      'settingsAccount': 'Cuenta',
      'settingsUsernameLabel': 'Usuario',
      'settingsSave': 'Guardar',
      'settingsServerUpdated': 'URL del servidor actualizada',
      'settingsSignOut': 'Cerrar sesi\u00f3n',
      'settingsSignOutSubtitle': 'Conserva todos los datos en cach\u00e9',
      'settingsSignOutTitle': 'Cerrar sesi\u00f3n',
      'settingsSignOutBody': 'Tus lecciones y diario en cach\u00e9 se conservar\u00e1n.\n\n\u00bfCerrar sesi\u00f3n?',
      'settingsStorageLabel': 'Tama\u00f1o de cach\u00e9',
      'settingsClearData': 'Borrar todos los datos',
      'settingsClearDataSubtitle': 'Elimina las lecciones y textos guardados aquí. Lo que aún no se ha enviado se conserva.',
      'settingsClearDataTitle': 'Borrar todos los datos',
      'settingsClearDataBody': 'Esto eliminar\u00e1 todos los archivos de lecci\u00f3n descargados (audio + texto) y la cach\u00e9 de la base de datos local.\n\nPermanecer\u00e1s conectado y podr\u00e1s volver a sincronizar desde el servidor.\n\nEsta acci\u00f3n no se puede deshacer. \u00bfContinuar?',
      'settingsClearButton': 'Borrar',
      'settingsDataCleared': 'Todos los datos en cach\u00e9 han sido borrados.',
      'settingsErrorClearing': 'Error al borrar datos: {error}',
      // Onboarding
      'homeWelcomeTitle': 'Empezar',
      'homeWelcomeBody': 'Escribe algunas frases sobre tu día y pulsa Guardar y crear la lección. La app las traduce y crea lecciones de audio en estilo TPRS.',
      'homeWelcomeTip': 'Consejo: las frases simples funcionan mejor. \u00abFui al mercado. Compr\u00e9 pan.\u00bb La app hace el resto.',
      'homeGoDiary': 'Escribir en el diario',
      // Help
      'helpTitle': 'C\u00f3mo funciona',
      'helpBody': '1. En Diario, escribe algunas frases sobre tu día en tu idioma y pulsa Guardar y crear la lección. El servidor las traduce y graba el audio con preguntas y respuestas.\n\n2. En Lecciones, escucha. Cada frase se resalta mientras suena. Pulsa una frase para ver su traducción.\n\n3. En Revisión, recuerda cada frase, muestra la respuesta y puntúate. La puntuación decide cuándo vuelve la frase.',
      'helpClose': 'Entendido',
      'retryButton': 'Reintentar',
      'refreshButton': 'Actualizar',
      'addButton': 'Añadir',
      'editTooltip': 'Editar',
      'removeTooltip': 'Eliminar',
      'confirmTooltip': 'Confirmar',
      'stopButton': 'Detener',
      'playAllButton': 'Reproducir todo',
      'skipButton': 'Omitir',
      'refreshTooltip': 'Actualizar',
      'helpTooltip': 'Ayuda',
      'settingsTooltip': 'Ajustes',
      'navHome': 'Inicio',
      'navReview': 'Revisión',
      'translationExercise': 'Ejercicio de traducción',
      'serverOffline': 'Servidor sin conexión',
      'serverUnreachableNoCache': 'Servidor no disponible — sin datos en caché.',
      'diaryTypeSentenceHint': 'Escribe una frase…',
      'diaryAddSentenceFirst': 'Añade al menos una frase primero.',
      'loginConnectionError': 'Error: {error}\n\nVerifica que la URL del servidor sea correcta y que el servidor sea accesible.',
      'homeProgress': 'Progreso',
      'homeMastered': 'Dominado',
      'homeInProgress': 'En progreso',
      'dueForReview': 'Para revisar',
      'newLesson': 'Nueva lección',
      'homeRecentlyStudied': 'Estudiado recientemente',
      'homeNoLessonsStudied': 'Aún no se ha estudiado ninguna lección.',
      'timeAgoJustNow': 'Ahora mismo',
      'timeAgoDays': 'hace {count}d',
      'timeAgoHours': 'hace {count}h',
      'timeAgoMinutes': 'hace {count}min',
      'lessonsMasteredCount': '{mastered}/{total} dominado(s)',
      'sentenceReviewTitle': 'Revisión de frases',
      'translationExerciseTitle': 'Ejercicio de traducción',
      'offlineShowingCached': 'Sin conexión. Tus puntuaciones se enviarán cuando el servidor esté disponible.',
      'offlineLoadNewSentences': 'Sin conexión. Conéctate al servidor para cargar frases que revisar.',
      'audioUnavailable': 'Audio no disponible',
      'allCaughtUp': '¡Todo al día!',
      'noSentencesDue': 'No hay frases pendientes de revisión ahora mismo.',
      'showQa': 'Mostrar P&R ({count} pares)',
      'hideQa': 'Ocultar P&R',
      'howWellDidYouRemember': '¿Qué tan bien lo recordaste?',
      'scoreAgain': 'Otra vez',
      'scoreHard': 'Difícil',
      'scoreGood': 'Bien',
      'scoreEasy': 'Fácil',
      'scoreSavedWillSync': 'Puntuación guardada (se sincronizará al conectarse)',
      'translationAttemptLabel': 'Tu traducción',
      'translateNowButton': 'Traducirla tú mientras tanto',
      'translationAttemptTitle': 'Tu traducción',
      'saveAttemptsButton': 'Guardar',
      'translationAttemptSaved': 'Traducciones guardadas.',
      'translationAttemptSavedLocally': 'Guardadas en este dispositivo. Se enviarán cuando el servidor esté disponible.',
      'fontSizeSmall': 'Pequeño',
      'fontSizeNormal': 'Normal',
      'fontSizeLarge': 'Grande',
      'fontSizeExtraLarge': 'Extra grande',
      'previousBlock': 'Bloque anterior',
      'nextBlock': 'Siguiente bloque',
      'audioNotDownloaded': 'El audio aún no está en este dispositivo.',
      'downloadingAudioWait': 'Descargando audio… por favor espera',
      'contentNotAvailable': 'El texto de esta lección no está disponible sin conexión.',
      'markedScore': 'Marcado {score}',
      'markedScoreWithInterval': 'Marcado {score} — próximo en {days} días',
      'settingsLessonPlayback': 'Reproducción de lecciones',
      'settingsAutoRepeatLesson': 'Repetición automática',
      'settingsAutoRepeatLessonSubtitle': 'Iniciar cada lección con el bucle de repetición activado por defecto',
      'settingsAutoCycleVariants': 'Continuar con la siguiente variante',
      'settingsAutoCycleVariantsSubtitle': 'Cuando termina una variante, reproducir automáticamente la siguiente: Original → Mejorada → Presente → Futuro, luego parar',
      'settingsFixEverything': 'Arreglar todo',
      'settingsFixEverythingSubtitle': 'Sincronizar diario, completar P&R faltantes y reconstruir el timing de audio en un solo paso',
      'settingsFillQaTranslations': 'Completar traducciones P&R faltantes',
      'settingsFillQaTranslationsSubtitle': 'Genera pares P&R no traducidos aún a tu idioma de estudio',
      'settingsRebuildAudioTiming': 'Reconstruir timing de audio',
      'settingsRebuildAudioTimingSubtitle': 'Recalcula la sincronización de subtítulos para todas las lecciones',
      'settingsForceAudioRegen': 'Forzar re-generación de audio',
      'settingsForceAudioRegenSubtitle': 'Vuelve a ejecutar TTS para cada lección (lento). Desactiva para solo recalcular el timing de los archivos existentes.',
      'settingsJobStarted': 'Iniciado — esto puede tardar varios minutos',
      'settingsJobError': 'Error: {error}',
      'statsTitle': 'Estadísticas y racha',
      'dayStreak': 'días de racha',
      'reviewedToday': '✓ {count} revisado(s) hoy',
      'noReviewsToday': 'Sin revisiones hoy',
      'statsOverview': 'Resumen',
      'statsTotalReviews': 'Total de revisiones',
      'statsReviewedTodayLabel': 'Revisado hoy',
      'statsNoScores': 'Aún no hay puntuaciones registradas.',
      'statsScoreDistribution': 'Distribución de puntuaciones',
      'driveModeTooltip': 'Modo conducción',
      'driveModeGenerateTitle': '¿Generar audio del modo conducción?',
      'driveModeGenerateBody': 'El audio en lengua nativa aún no está disponible. ¿Generarlo ahora?',
      'driveModeGenerateConfirm': 'Generar',
      'driveModeOfflineError': 'Audio del modo conducción no disponible sin conexión.',
      'driveModeBlockOf': 'Bloque {current} de {total}',
      'driveModeSettingsButton': 'Generar audio del modo conducción (todas las lecciones)',
      'driveModeAudioPending': 'Audio nativo pendiente',
      'driveModeConfigMissing': 'El modo conducción requiere input_voice en la configuración',
      'today': 'Hoy',
      'closeButton': 'Cerrar',
      'playButton': 'Reproducir',
      'pauseButton': 'Pausa',
      'discardButton': 'Descartar',
      'textSize': 'Tamaño del texto',
      'showAnswer': 'Mostrar respuesta',
      'back10Seconds': 'Retroceder 10 segundos',
      'forward10Seconds': 'Avanzar 10 segundos',
      'repeatOff': 'Repetir: desactivado',
      'repeatBlock': 'Repetir: este bloque',
      'repeatLesson': 'Repetir: toda la lección',
      'restartLesson': 'Reiniciar la lección',
      'showDiaryText': 'Mostrar el texto del diario',
      'variantOriginal': 'Original',
      'variantEnhanced': 'Mejorada',
      'variantPresent': 'Presente',
      'variantFuture': 'Futuro',
      'listenToLesson': 'Escuchar la lección',
      'noLessonYet': 'Aún sin lección',
      'lessonNotAvailable': 'Esta lección no está disponible ahora mismo.',
      'dayNotAvailable': 'No se pudo cargar este día. Comprueba la conexión con el servidor.',
      'syncPreparing': 'Preparando la descarga…',
      'syncDownloading': 'Descargando {current} de {total}…',
      'syncCachingText': 'Descargando los textos…',
      'syncedFilesOne': '1 archivo nuevo descargado',
      'syncedFilesOther': '{count} archivos nuevos descargados',
      'syncedAudioOne': 'Audio listo para 1 frase',
      'syncedAudioOther': 'Audio listo para {count} frases',
      'generationRunning': 'Creando tu lección. Puedes seguir usando la app.',
      'generationDone': 'Tu lección está lista.',
      'generationFailed': 'No se pudo crear la lección. Tus frases están guardadas.',
      'generationUnavailable': 'El servidor no confirmó la lección. Prueba más tarde «Crear lecciones que faltan» en Diario.',
      'generationDetails': 'Detalles',
      'diaryNewEntry': 'Nueva entrada',
      'diaryHint': 'Escribe una frase cada vez. Tu texto se conserva hasta que lo guardes.',
      'diarySaveAndCreate': 'Guardar y crear la lección',
      'diaryPastDays': 'Días anteriores',
      'diaryCreateMissing': 'Crear lecciones que faltan',
      'diaryEntrySavedOne': '1 frase guardada.',
      'diaryEntrySavedOther': '{count} frases guardadas.',
      'diarySavedOffline': 'Guardado en este dispositivo. Se enviará y se creará la lección cuando el servidor esté disponible.',
      'diaryNotSaved': 'No guardado: {error}',
      'discardAttemptsQuestion': '¿Salir sin guardar tus traducciones?',
      'sentenceCountOne': '1 frase',
      'sentenceCountOther': '{count} frases',
      'sentenceReviewSubtitle': 'Escucha una frase y recuerda qué significa',
      'translationExerciseSubtitle': 'Lee tu propia frase y tradúcela',
      'statsSubtitle': 'Tu racha y tus puntuaciones',
      'statsUnavailable': 'Las estadísticas necesitan conexión con un servidor actualizado.',
      'statusNew': 'nueva',
      'statusLearning': 'en progreso',
      'statusMastered': 'dominada',
      'homeNew': 'Nuevo',
      'homeStartReview': 'Empezar revisión',
      'intervalDays': '{count} d',
      'scoreRejected': 'Puntuación no guardada: esta frase ya no está en el servidor.',
      'downloadReviewAudio': 'Descargar el audio de esta revisión',
      'settingsAppearance': 'Apariencia',
      'settingsAdvanced': 'Avanzado',
      'themeSystem': 'Sistema',
      'themeLight': 'Claro',
      'themeDark': 'Oscuro',
      'driveModeGenerating': 'Creando el audio del modo conducción…',
      'driveModeSettingsSubtitle': 'Graba también tus propias frases, para escuchar con manos libres',
    },
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'fr', 'es'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
