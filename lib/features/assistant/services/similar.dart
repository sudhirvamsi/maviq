/// Words that are nearly the same, for typing mistakes.
abstract final class Similar {
  static final word = RegExp(r'[\p{L}\p{M}]+', unicode: true);

  static final _indian = RegExp('[\u0600-\u06FF\u0900-\u0D7F]');

  static List<String> words(String text) => [for (final m in word.allMatches(text.toLowerCase())) m[0]!];

  /// How many letters must be added, left out, changed or swapped with the next.
  static int distance(String a, String b) {
    var before = <int>[], last = [for (var j = 0; j <= b.length; j++) j];
    for (var i = 1; i <= a.length; i++) {
      final row = [i];
      for (var j = 1; j <= b.length; j++) {
        var d = last[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
        if (last[j] + 1 < d) d = last[j] + 1;
        if (row[j - 1] + 1 < d) d = row[j - 1] + 1;
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] && before[j - 2] + 1 < d) d = before[j - 2] + 1;
        row.add(d);
      }
      before = last;
      last = row;
    }
    return last.last;
  }

  /// How a word sounds, for people who spell by ear: "nopi" and "noppi", "payn"
  /// and "pain", "kaalu" and "kalu" are the same.
  static String sound(String word) {
    var s = word;
    for (final (from, to) in _sounds) {
      s = s.replaceAll(from, to);
    }
    return s;
  }

  static final _sounds = [
    (RegExp('ck'), 'k'), (RegExp('ph'), 'f'), (RegExp('ch'), '1'), (RegExp('sh'), 's'), (RegExp('(?<=[tdbgkjp])h'), ''), //
    (RegExp('[cq]'), 'k'), (RegExp('1'), 'c'), (RegExp('w'), 'v'), (RegExp('z'), 'j'), (RegExp('x'), 'ks'), //
    (RegExp('ee|ea|ii'), 'i'), (RegExp('oo|uu'), 'u'), (RegExp('a[iy]e?|ei|ey(?=.)'), 'e'), (RegExp(r'(y|ey|ie)$'), 'i'), (RegExp(r'(?<=...)e$'), ''), //
    (RegExp('aa+'), 'a'), for (final c in 'abcdefgijklmnoprstuv'.split('')) (RegExp('$c$c+'), c),
  ];

  /// Whether [typed] can be a slip for [word]. People seldom miss the first letter.
  static bool close(String typed, String word) {
    if (typed == word) return true;
    final a = sound(typed), b = sound(word);
    if (typed.length >= 3 && a.length >= 3 && (a == b || (b.length >= 5 && a[0] == b[0] && distance(a, b) == 1))) return true;
    if (typed.length < 3 || word.length < 3 || typed[0] != word[0]) return false;
    // Three letters are too few to change one: only swapped ones count.
    if (typed.length == 3 && word.length == 3) return typed[1] == word[2] && typed[2] == word[1];
    // An Indian syllable takes several characters, so its words are longer.
    final long = _indian.hasMatch(word) ? 6 : 7;
    return distance(typed, word) <= (word.length >= long ? 2 : 1);
  }

  /// Whether every word of [typed] is like the start of some word in [text].
  static bool contains(String text, String typed) {
    final have = words(text), want = words(typed);
    return want.isNotEmpty && want.every((t) => have.any((w) => close(t, w) || (t.length >= 4 && w.length > t.length && close(t, w.substring(0, t.length)))));
  }
}
