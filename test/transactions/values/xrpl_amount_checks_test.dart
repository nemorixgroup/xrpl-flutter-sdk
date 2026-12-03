import 'package:flutter_test/flutter_test.dart';
import 'package:xrpl_flutter_sdk/src/transactions/values/xrpl_amount_checks.dart';
import 'package:xrpl_flutter_sdk/src/transactions/values/xrpl_currency_amount.dart';

const _issuer = 'rP9jPyP5kyvFRb6ZiRghAGw5u8SGAmU4bd';

XrplCurrencyAmount _issued(String value) => XrplCurrencyAmount.issued(
      currency: 'TST',
      issuer: _issuer,
      value: value,
    );

Matcher _argumentErrorNamed(String name) => throwsA(
      isA<ArgumentError>().having((e) => e.name, 'name', name),
    );

void main() {
  group('XrplAmountChecks.requirePositive', () {
    test('accepts positive XRP drops', () {
      XrplAmountChecks.requirePositive(
        const XrplCurrencyAmount.xrp('1'),
        'amount',
      );
    });

    test('accepts a positive issued value', () {
      XrplAmountChecks.requirePositive(_issued('0.000001'), 'amount');
    });

    test('rejects zero XRP drops', () {
      expect(
        () => XrplAmountChecks.requirePositive(
          const XrplCurrencyAmount.xrp('0'),
          'amount',
        ),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects negative XRP drops', () {
      expect(
        () => XrplAmountChecks.requirePositive(
          const XrplCurrencyAmount.xrp('-5'),
          'amount2',
        ),
        _argumentErrorNamed('amount2'),
      );
    });

    test('rejects XRP drops that are not a number', () {
      expect(
        () => XrplAmountChecks.requirePositive(
          const XrplCurrencyAmount.xrp('abc'),
          'amount',
        ),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects a zero issued value', () {
      expect(
        () => XrplAmountChecks.requirePositive(_issued('0'), 'amount'),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects a negative issued value', () {
      expect(
        () => XrplAmountChecks.requirePositive(_issued('-1'), 'amount'),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects an issued value that is not a number', () {
      for (final bad in ['abc', 'NaN', 'Infinity']) {
        expect(
          () => XrplAmountChecks.requirePositive(_issued(bad), 'amount'),
          _argumentErrorNamed('amount'),
          reason: bad,
        );
      }
    });

    test('names the parameter and the problem in the message', () {
      expect(
        () => XrplAmountChecks.requirePositive(_issued('0'), 'ePrice'),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'ePrice').having(
                (e) => e.message,
                'message',
                'must be a positive amount',
              ),
        ),
      );
    });
  });

  group('XrplAmountChecks.requireNonNegative', () {
    test('accepts zero XRP drops', () {
      XrplAmountChecks.requireNonNegative(
        const XrplCurrencyAmount.xrp('0'),
        'amount',
      );
    });

    test('accepts a zero issued value', () {
      XrplAmountChecks.requireNonNegative(_issued('0'), 'amount');
    });

    test('accepts positive values', () {
      XrplAmountChecks.requireNonNegative(
        const XrplCurrencyAmount.xrp('7'),
        'amount',
      );
      XrplAmountChecks.requireNonNegative(_issued('7.5'), 'amount');
    });

    test('rejects negative XRP drops', () {
      expect(
        () => XrplAmountChecks.requireNonNegative(
          const XrplCurrencyAmount.xrp('-1'),
          'amount',
        ),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects a negative issued value', () {
      expect(
        () => XrplAmountChecks.requireNonNegative(_issued('-0.5'), 'amount'),
        _argumentErrorNamed('amount'),
      );
    });

    test('rejects values that are not a number', () {
      for (final bad in ['abc', 'NaN', 'Infinity']) {
        expect(
          () => XrplAmountChecks.requireNonNegative(_issued(bad), 'amount'),
          _argumentErrorNamed('amount'),
          reason: bad,
        );
      }
    });

    test('names the parameter and the problem in the message', () {
      expect(
        () => XrplAmountChecks.requireNonNegative(_issued('-1'), 'amount'),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'amount').having(
                (e) => e.message,
                'message',
                'must not be negative',
              ),
        ),
      );
    });
  });

  group('XrplAmountChecks.requireLpToken', () {
    test('accepts a positive issued value', () {
      XrplAmountChecks.requireLpToken(_issued('10'), 'lpTokenOut');
    });

    test('rejects XRP, even when positive', () {
      expect(
        () => XrplAmountChecks.requireLpToken(
          const XrplCurrencyAmount.xrp('1000000'),
          'lpTokenOut',
        ),
        throwsA(
          isA<ArgumentError>()
              .having((e) => e.name, 'name', 'lpTokenOut')
              .having(
                (e) => e.message,
                'message',
                'must be an LP token (an issued currency), not XRP',
              ),
        ),
      );
    });

    test('rejects a zero issued value', () {
      expect(
        () => XrplAmountChecks.requireLpToken(_issued('0'), 'lpTokenIn'),
        _argumentErrorNamed('lpTokenIn'),
      );
    });

    test('rejects a negative issued value', () {
      expect(
        () => XrplAmountChecks.requireLpToken(_issued('-3'), 'lpTokenIn'),
        _argumentErrorNamed('lpTokenIn'),
      );
    });
  });
}
