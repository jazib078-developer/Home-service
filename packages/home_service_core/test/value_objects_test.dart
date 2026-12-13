import 'package:home_service_core/home_service_core.dart';
import 'package:test/test.dart';

void main() {
  group('CnicNumber', () {
    test('parses dashed and raw 13-digit Faisalabad CNICs', () {
      final a = CnicNumber.parse('33100-1234567-1');
      final b = CnicNumber.parse('3310012345671');

      expect(a, equals(b));
      expect(a.formatted, '33100-1234567-1');
      expect(a.masked, '33100-*******-1');
    });

    test('rejects invalid length, repeated digits, and invalid region code', () {
      expect(() => CnicNumber.parse('33100-12345'), throwsA(isA<ValidationException>()));
      expect(() => CnicNumber.parse('1111111111111'), throwsA(isA<ValidationException>()));
      expect(() => CnicNumber.parse('9310012345671'), throwsA(isA<ValidationException>()));
    });
  });

  group('PakistaniPhone', () {
    test('normalizes local 03XX and +92 formats to E.164', () {
      final p1 = PakistaniPhone.parse('0307-9441652');
      final p2 = PakistaniPhone.parse('+92 307 9441652');
      final p3 = PakistaniPhone.parse('923079441652');

      expect(p1.e164, '+923079441652');
      expect(p1, equals(p2));
      expect(p2, equals(p3));
      expect(p1.localFormatted, '0307-9441652');
    });

    test('rejects non-mobile or malformed numbers', () {
      expect(() => PakistaniPhone.parse('0412345678'), throwsA(isA<ValidationException>()));
      expect(() => PakistaniPhone.parse('12345'), throwsA(isA<ValidationException>()));
    });
  });

  group('MoneyPkr', () {
    test('formats PKR amounts cleanly and rejects negative numbers', () {
      expect(MoneyPkr.fromInt(2500).formatted, 'PKR 2,500');
      expect(() => MoneyPkr.fromInt(-10), throwsA(isA<ValidationException>()));
    });
  });
}
