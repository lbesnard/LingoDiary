import '../utils/lesson_info.dart';
import 'api_service.dart';
import 'local_db_service.dart';

/// The lesson of a day, from the device or else from the server.
/// Null when there is none, or when it can't be looked up offline.
Future<Map<String, dynamic>?> findLesson(String date) async {
  final wanted = date.replaceAll('/', '-');
  Map<String, dynamic>? match(List<Map<String, dynamic>> lessons) {
    for (final lesson in lessons) {
      if (lessonDate(lesson) == wanted) return lesson;
    }
    return null;
  }

  final cached = match(await LocalDbService.getLessons());
  if (cached != null) return cached;
  try {
    final lessons = await ApiService.getLessons();
    await LocalDbService.saveLessons(lessons);
    return match(lessons);
  } catch (_) {
    return null;
  }
}
