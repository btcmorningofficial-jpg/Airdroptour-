
class PostGuard {
  static DateTime? _last;
  static String _lastText = '';

  static String _norm(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp(r'[\u200B-\u200F\u2060\uFEFF]'), '');
    t = t.replaceAll(RegExp(r'[\(\[\{]\s*at\s*[\)\]\}]'), '@');
    t = t.replaceAll(RegExp(r'[\(\[\{]\s*(dot|nokta)\s*[\)\]\}]'), '.');
    t = t.replaceAll(RegExp(r'\s+(dot|nokta)\s+'), '.');
    return t;
  }

  static String? check(String text, {bool isAdmin = false}) {
    if (isAdmin) return null;
    final t = _norm(text);
    final compact = t.replaceAll(RegExp(r'[^a-z0-9]'), '');

    const providers = [
      'gmail', 'hotmail', 'outlook', 'yahoo', 'yandex',
      'icloud', 'protonmail', 'mailcom',
    ];
    final hasMail = RegExp(r'@\s*[a-z0-9_]').hasMatch(t) ||
        providers.any((p) => compact.contains(p));

    final hasLink =
        RegExp(r'(https?:|www\s*\.|t\s*\.\s*me|wa\s*\.\s*me|bit\s*\.\s*ly|discord\s*\.\s*gg)')
                .hasMatch(t) ||
            RegExp(r'[a-z0-9\-]\.(com|net|org|io|xyz|info|me|co|app|link|site|online|top|tr|ru|ly|club|live|shop|store|biz|cc|vip|click)\b')
                .hasMatch(t) ||
            RegExp(r'[a-z0-9\-]\s*\.\s*(com|xyz|org)\b').hasMatch(t) ||
            compact.contains('dotcom');

    if (hasMail || hasLink) {
      return 'Emails, links and contact info are not allowed in posts.';
    }

    final now = DateTime.now();
    if (_last != null && now.difference(_last!).inSeconds < 60) {
      return 'Please wait a minute before posting again.';
    }
    if (t.trim() == _lastText) {
      return 'You already posted this.';
    }
    return null;
  }

  static void markPosted(String text) {
    _last = DateTime.now();
    _lastText = _norm(text).trim();
  }
}
