import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/validators.dart';

void main() {
  test('name', () {
    expect(Validators.name('Priya Shetty'), isNull);
    expect(Validators.name("D'Souza-Rao"), isNull);
    expect(Validators.name(''), isNotNull);
    expect(Validators.name('P'), isNotNull);
    expect(Validators.name('Priya123'), isNotNull);
  });

  test('email', () {
    expect(Validators.email('priya.s+qa@example.co.in'), isNull);
    expect(Validators.email('priya@'), isNotNull);
    expect(Validators.email('not an email'), isNotNull);
  });

  test('phone accepts Indian mobile formats', () {
    for (final ok in [
      '9876543210',
      '+91 98765 43210',
      '+91-9876543210',
      '919876543210',
      '09876543210',
    ]) {
      expect(Validators.phone(ok), isNull, reason: ok);
      expect(Validators.normalisePhone(ok), '9876543210', reason: ok);
    }
    for (final bad in ['', '12345', '5876543210', '98765432100']) {
      expect(Validators.phone(bad), isNotNull, reason: bad);
    }
  });

  test('title and description lengths', () {
    expect(Validators.title('Crash'), isNull);
    expect(Validators.title('ab'), isNotNull);
    expect(Validators.description('Too short'), isNotNull);
    expect(Validators.description('It crashes every time I save.'), isNull);
    expect(Validators.description('x' * 1001), isNotNull);
  });
}
