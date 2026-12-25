import 'package:flutter_test/flutter_test.dart';
import 'package:lingodiary_app/utils/word_diff.dart';

List<String> _wrong(String attempt, String answer) => [
      for (final w in diffWords(attempt, answer))
        if (!w.matches) w.word
    ];

void main() {
  test('ignores case and punctuation', () {
    expect(_wrong('jeg gikk på butikken', 'Jeg gikk på butikken.'), isEmpty);
  });

  test('marks a wrong word only', () {
    expect(_wrong('Jeg går på butikken', 'Jeg gikk på butikken.'), ['går']);
  });

  test('a missing word does not make the rest wrong', () {
    expect(_wrong('Jeg på butikken', 'Jeg gikk på butikken.'), isEmpty);
  });

  test('words in the wrong order are marked', () {
    expect(_wrong('I dag jeg spiste', 'I dag spiste jeg').length, 1);
  });

  test('keeps every word of the attempt', () {
    expect(diffWords('a – b  c', 'x').map((w) => w.word), ['a', '–', 'b', 'c']);
  });
}
