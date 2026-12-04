/// Form validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static const nameMax = 60;
  static const emailMax = 100;
  static const titleMax = 80;
  static const descriptionMin = 10;
  static const descriptionMax = 1000;

  static final _name = RegExp(r"^[\p{L}][\p{L} .'-]*$", unicode: true);
  static final _email = RegExp(
    r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$',
  );

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter the userâ€™s name';
    if (s.length < 2) return 'Name is too short';
    if (s.length > nameMax) return 'Keep it under $nameMax characters';
    if (!_name.hasMatch(s)) return 'Use letters, spaces, . \' or -';
    return null;
  }

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter an email address';
    if (s.length > emailMax || !_email.hasMatch(s)) {
      return 'That doesnâ€™t look like an email address';
    }
    return null;
  }

  /// Indian mobile number: 10 digits starting 6â€“9, with an optional +91 / 91
  /// / 0 prefix. Spaces and dashes are ignored.
  static String? phone(String? v) {
    final digits = normalisePhone(v);
    if (digits.isEmpty) return 'Enter a contact number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Enter a 10-digit mobile number';
    }
    return null;
  }

  /// `+91 98765-43210` -> `9876543210`.
  static String normalisePhone(String? v) {
    var d = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (d.startsWith('+91')) {
      d = d.substring(3);
    } else if (d.length == 12 && d.startsWith('91')) {
      d = d.substring(2);
    } else if (d.length == 11 && d.startsWith('0')) {
      d = d.substring(1);
    }
    return d;
  }

  static String? title(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Give the issue a short title';
    if (s.length < 3) return 'Title is too short';
    if (s.length > titleMax) return 'Keep it under $titleMax characters';
    return null;
  }

  static String? description(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Describe what happened';
    if (s.length < descriptionMin) {
      return 'Add a little more detail (at least $descriptionMin characters)';
    }
    if (s.length > descriptionMax) {
      return 'Keep it under $descriptionMax characters';
    }
    return null;
  }
}
