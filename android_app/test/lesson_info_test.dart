import 'package:flutter_test/flutter_test.dart';
import 'package:lingodiary_app/utils/lesson_info.dart';

void main() {
  test('the date is not part of the title', () {
    final lesson = {'display': '2026-05-01_En dag i parken', 'base': 'x'};
    expect(lessonTitle(lesson), 'En dag i parken');
    expect(lessonDate(lesson), '2026-05-01');
  });

  test('a lesson without a title has an empty one', () {
    expect(lessonTitle({'display': '2026-05-01'}), '');
  });

  test('the date can come from the file name', () {
    expect(lessonDate({'display': 'Tur', 'base': 'Diary_TPRS_2025-04-07_Tur'}),
        '2025-04-07');
  });
}
