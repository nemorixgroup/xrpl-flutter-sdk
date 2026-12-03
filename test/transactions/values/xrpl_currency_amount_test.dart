import 'package:flutter_test/flutter_test.dart';
import 'package:xrpl_flutter_sdk/src/transactions/values/xrpl_currency_amount.dart';

void main() {
  group('XrplCurrencyAmount.xrp', () {
    const amount = XrplCurrencyAmount.xrp('6000000');

    test('isXrp is true', () {
      expect(amount.isXrp, isTrue);
    });

    test('toJson returns the plain drops string', () {
      expect(amount.toJson(), '6000000');
    });

    test('currency/issuer/value are all null', () {
      expect(amount.currency, isNull);
      expect(amount.issuer, isNull);
      expect(amount.value, isNull);
    });
  });

  group('XrplCurrencyAmount.issued', () {
    const amount = XrplCurrencyAmount.issued(
      currency: 'GKO',
      issuer: 'ruazs5h1qEsqpke88pcqnaseXdm6od2xc',
      value: '2',
    );

    test('isXrp is false', () {
      expect(amount.isXrp, isFalse);
    });

    test('toJson returns the currency/issuer/value object', () {
      expect(amount.toJson(), {
        'currency': 'GKO',
        'issuer': 'ruazs5h1qEsqpke88pcqnaseXdm6od2xc',
        'value': '2',
      });
    });

    test('drops is null', () {
      expect(amount.drops, isNull);
    });
  });

  group('XrplCurrencyAmount const usage', () {
    test('both constructors can be used as const', () {
      // Compiles as const - confirms the ergonomic const usage this
      // class is designed to preserve, matching XrplPayment's own
      // const-constructor style.
      const xrp = XrplCurrencyAmount.xrp('10');
      const issued = XrplCurrencyAmount.issued(
        currency: 'USD',
        issuer: 'rIssuerAddress...',
        value: '100',
      );
      expect(xrp.isXrp, isTrue);
      expect(issued.isXrp, isFalse);
    });
  });

  group('XrplCurrencyAmount equality', () {
    // Built from non-const strings so equality is exercised on the
    // field values, not on const canonicalization.
    XrplCurrencyAmount xrp(String drops) => XrplCurrencyAmount.xrp(drops);
    XrplCurrencyAmount issued({
      String currency = 'GKO',
      String issuer = 'ruazs5h1qEsqpke88pcqnaseXdm6od2xc',
      String value = '2',
    }) {
      return XrplCurrencyAmount.issued(
        currency: currency,
        issuer: issuer,
        value: value,
      );
    }

    test('equal XRP amounts are == and share a hashCode', () {
      final a = xrp(['10', '0'].join());
      final b = xrp(['1', '00'].join());
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('XRP amounts with different drops are not equal', () {
      expect(xrp('10'), isNot(equals(xrp('11'))));
    });

    test('equal issued amounts are == and share a hashCode', () {
      final a = issued(value: ['1', '00'].join());
      final b = issued(value: ['10', '0'].join());
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('issued amounts differ by currency, issuer or value', () {
      final base = issued();
      expect(base, isNot(equals(issued(currency: 'USD'))));
      expect(
        base,
        isNot(equals(issued(issuer: 'rPT1Sjq2YGrBMTttX4GZHjKu9dyfzbpAYe'))),
      );
      expect(base, isNot(equals(issued(value: '3'))));
    });

    test('an XRP amount never equals an issued amount', () {
      expect(xrp('2'), isNot(equals(issued())));
    });

    test('equality is structural, not numeric ("1" != "1.0")', () {
      expect(issued(value: '1'), isNot(equals(issued(value: '1.0'))));
    });

    test('usable as a Set element / Map key', () {
      final set = {
        xrp('10'),
        xrp(['1', '0'].join()),
        issued(),
      };
      expect(set.length, 2);
    });

    test('toString names the shape and its fields', () {
      expect(xrp('10').toString(), 'XrplCurrencyAmount.xrp(10)');
      expect(
        issued().toString(),
        'XrplCurrencyAmount.issued(currency: GKO, '
        'issuer: ruazs5h1qEsqpke88pcqnaseXdm6od2xc, value: 2)',
      );
    });
  });
}
