import 'dart:math' as math;

/// One searchable field of an item and how much a match in it counts.
class SearchField {
  const SearchField(this.text, {this.weight = 1});

  final String text;
  final double weight;
}

/// Small typo-tolerant search. Every word of the query must match some word
/// of some field (in any order). A word matches when it is equal, a prefix,
/// a substring, within a few typos (Damerau–Levenshtein), or its letters
/// appear in order ("crsh" -> "crash"). Better matches in heavier fields
/// score higher.
abstract final class FuzzySearch {
  /// Items that match [query], best first. Ties keep their input order.
  static List<T> rank<T>(
    String query,
    Iterable<T> items,
    List<SearchField> Function(T item) fields,
  ) {
    final terms = tokens(query);
    if (terms.isEmpty) return items.toList();
    final scored = <(T, double, int)>[];
    var i = 0;
    for (final item in items) {
      final s = score(terms, fields(item));
      if (s > 0) scored.add((item, s, i));
      i++;
    }
    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      return byScore != 0 ? byScore : a.$3.compareTo(b.$3);
    });
    return [for (final s in scored) s.$1];
  }

  /// 0 when some query term matches nothing; otherwise higher is better.
  static double score(List<String> terms, List<SearchField> fields) {
    final fieldWords = [for (final f in fields) (tokens(f.text), f.weight)];
    var total = 0.0;
    for (final term in terms) {
      var best = 0.0;
      for (final (words, weight) in fieldWords) {
        for (final word in words) {
          final s = termScore(term, word) * weight;
          if (s > best) best = s;
        }
      }
      if (best == 0) return 0;
      total += best;
    }
    return total;
  }

  /// How well one query term matches one word, from 0 to 1.
  static double termScore(String term, String word) {
    if (term.isEmpty || word.isEmpty) return 0;
    if (word == term) return 1;
    if (word.startsWith(term)) return 0.9;
    if (term.length >= 3 && word.contains(term)) return 0.75;

    // Numbers (phones, versions) must match literally: one wrong digit is
    // a different number, not a typo.
    if (_digits.hasMatch(term)) return 0;

    final allowed = maxTypos(term.length);
    if (allowed > 0) {
      // Compare with the whole word, and with its start (typo in a prefix).
      final whole = distance(term, word);
      final head = word.length > term.length
          ? distance(term, word.substring(0, term.length))
          : whole;
      final d = math.min(whole, head);
      if (d <= allowed) return 0.65 - 0.1 * d;
    }

    if (term.length >= 3 && isSubsequence(term, word)) {
      return 0.45 * term.length / word.length;
    }
    return 0;
  }

  static final _digits = RegExp(r'^\d+$');

  static int maxTypos(int length) => length <= 3 ? 0 : (length <= 6 ? 1 : 2);

  /// Lower-cased words, accents removed. Phone numbers keep their digits
  /// together ("+91 98765-43210" -> "91", "9876543210").
  static List<String> tokens(String text) {
    final cleaned = _fold(text.toLowerCase())
        .replaceAllMapped(RegExp(r'(\d)[\s-]+(?=\d)'), (m) => m[1]!)
        .replaceAll(RegExp(r'[^a-z0-9@._]+'), ' ');
    final words = <String>[];
    for (var w in cleaned.split(' ')) {
      if (w.isEmpty) continue;
      // Indian phone numbers: drop a 91 country code or a leading 0, as the
      // form does when it saves them.
      if (_digits.hasMatch(w)) {
        if (w.length == 12 && w.startsWith('91')) w = w.substring(2);
        if (w.length == 11 && w.startsWith('0')) w = w.substring(1);
      }
      words.add(w);
      // Also index the parts of emails and dotted words.
      if (w.contains(RegExp(r'[@._]'))) {
        words.addAll(w.split(RegExp(r'[@._]+')).where((s) => s.isNotEmpty));
      }
    }
    return words;
  }

  static bool isSubsequence(String needle, String hay) {
    var i = 0;
    for (var j = 0; j < hay.length && i < needle.length; j++) {
      if (hay.codeUnitAt(j) == needle.codeUnitAt(i)) i++;
    }
    return i == needle.length;
  }

  /// Optimal-string-alignment Damerau–Levenshtein distance (a swap of two
  /// neighbouring letters counts as one typo).
  static int distance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev2 = List<int>.filled(b.length + 1, 0);
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var cur = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var v = math.min(
          math.min(prev[j] + 1, cur[j - 1] + 1),
          prev[j - 1] + cost,
        );
        if (i > 1 &&
            j > 1 &&
            a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
          v = math.min(v, prev2[j - 2] + 1);
        }
        cur[j] = v;
      }
      final t = prev2;
      prev2 = prev;
      prev = cur;
      cur = t;
    }
    return prev[b.length];
  }

  static const _accents = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', //
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', //
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', //
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', //
    'ñ': 'n', 'ç': 'c', 'ý': 'y', 'ÿ': 'y',
  };

  static String _fold(String s) {
    if (!s.runes.any((r) => r > 127)) return s;
    final b = StringBuffer();
    for (final ch in s.split('')) {
      b.write(_accents[ch] ?? ch);
    }
    return b.toString();
  }
}
