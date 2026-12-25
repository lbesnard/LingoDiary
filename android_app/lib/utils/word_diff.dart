/// A word of a sentence, and whether the other sentence has it in place.
typedef DiffWord = ({String word, bool matches});

String _normalize(String word) => word
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// Compares [attempt] with [answer] word by word, ignoring case and
/// punctuation.  Returns the words of [attempt]: those that are part of the
/// longest run of words shared with the answer, in order, match.
List<DiffWord> diffWords(String attempt, String answer) {
  final a = attempt.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final na = a.map(_normalize).toList();
  final nb = answer
      .split(RegExp(r'\s+'))
      .map(_normalize)
      .where((w) => w.isNotEmpty)
      .toList();

  // lengths[i][j]: longest common subsequence of na[i..] and nb[j..]
  final lengths = List.generate(a.length + 1, (_) => List.filled(nb.length + 1, 0));
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = nb.length - 1; j >= 0; j--) {
      lengths[i][j] = na[i] == nb[j]
          ? lengths[i + 1][j + 1] + 1
          : (lengths[i + 1][j] > lengths[i][j + 1]
              ? lengths[i + 1][j]
              : lengths[i][j + 1]);
    }
  }

  final result = <DiffWord>[];
  var j = 0;
  for (var i = 0; i < a.length; i++) {
    if (na[i].isEmpty) {
      result.add((word: a[i], matches: true)); // punctuation on its own
      continue;
    }
    while (j < nb.length && na[i] != nb[j] && lengths[i][j + 1] == lengths[i][j]) {
      j++;
    }
    final matches = j < nb.length && na[i] == nb[j];
    if (matches) j++;
    result.add((word: a[i], matches: matches));
  }
  return result;
}
