import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:xrpl_flutter_sdk/src/exceptions/xrpl_crypto_exception.dart';
import 'package:xrpl_flutter_sdk/src/transactions/binary/xrpl_amount_serializer.dart';

Uint8List _hexToBytes(String hex) {
  final result = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < hex.length; i += 2) {
    result[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
  }
  return result;
}

void main() {
  group(
      'XrplAmountSerializer.encodeXrpAmount against the official '
      'OfferCreate example', () {
    test('matches TakerGets (15000000000 drops)', () {
      final encoded = XrplAmountSerializer.encodeXrpAmount('15000000000');
      expect(encoded, _hexToBytes('400000037e11d600'));
    });

    test('matches Fee (10 drops)', () {
      final encoded = XrplAmountSerializer.encodeXrpAmount('10');
      expect(encoded, _hexToBytes('400000000000000a'));
    });

    test('throws for a negative amount', () {
      expect(
        () => XrplAmountSerializer.encodeXrpAmount('-1'),
        throwsA(isA<XrplCryptoException>()),
      );
    });

    test('throws for a non-numeric value', () {
      expect(
        () => XrplAmountSerializer.encodeXrpAmount('abc'),
        throwsA(isA<XrplCryptoException>()),
      );
    });
  });

  group(
      'XrplAmountSerializer.encodeIssuedCurrencyAmount against the '
      'official OfferCreate example (TakerPays: 7072.8 USD)', () {
    // The issuer address here is independently derived (via this SDK's
    // own already-verified base58 checksum encoding) from the exact
    // 20-byte issuer Account ID published in the official example's
    // binary - not an official address string itself, but a
    // deterministic, verifiable encoding of official bytes.
    test('matches the official 48-byte value+currency+issuer encoding', () {
      final encoded = XrplAmountSerializer.encodeIssuedCurrencyAmount(
        currency: 'USD',
        issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
        value: '7072.8',
      );
      expect(
        encoded,
        _hexToBytes(
          'd55920ac9391400000000000000000000000000055534400000000'
          '000a20b3c85f482532a9578dbb3950b85ca06594d1',
        ),
      );
    });
  });

  group('XrplAmountSerializer.encodeIssuedCurrencyAmount general behavior', () {
    test('encodes a whole-number value correctly (1000)', () {
      final encoded = XrplAmountSerializer.encodeIssuedCurrencyAmount(
        currency: 'USD',
        issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
        value: '1000',
      );
      final valueBytes = encoded.sublist(0, 8);
      expect(valueBytes, _hexToBytes('d5438d7ea4c68000'));
    });

    test('encodes zero with the special fixed encoding', () {
      final encoded = XrplAmountSerializer.encodeIssuedCurrencyAmount(
        currency: 'USD',
        issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
        value: '0',
      );
      final valueBytes = encoded.sublist(0, 8);
      expect(valueBytes, _hexToBytes('8000000000000000'));
    });

    test(
        'rejects a currency code that is neither 3 letters nor 40 hex '
        'characters', () {
      expect(
        () => XrplAmountSerializer.encodeIssuedCurrencyAmount(
          currency: 'TOOLONG',
          issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
          value: '100',
        ),
        throwsA(isA<XrplCryptoException>()),
      );
    });
  });

  group('XrplAmountSerializer.encodeIssuedCurrencyAmount value validation', () {
    test('throws for a value with more than one decimal point', () {
      expect(
        () => XrplAmountSerializer.encodeIssuedCurrencyAmount(
          currency: 'USD',
          issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
          value: '1.2.3',
        ),
        throwsA(isA<XrplCryptoException>()),
      );
    });

    test('throws for a value containing non-numeric characters', () {
      expect(
        () => XrplAmountSerializer.encodeIssuedCurrencyAmount(
          currency: 'USD',
          issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
          value: '12a.5',
        ),
        throwsA(isA<XrplCryptoException>()),
      );
    });

    test('throws for an empty value', () {
      expect(
        () => XrplAmountSerializer.encodeIssuedCurrencyAmount(
          currency: 'USD',
          issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
          value: '',
        ),
        throwsA(isA<XrplCryptoException>()),
      );
    });
  });

  group(
      'XrplAmountSerializer.encodeIssuedCurrencyAmount precision '
      '(expected bytes from xrpl-py)', () {
    Uint8List valueBytes(String value) {
      return XrplAmountSerializer.encodeIssuedCurrencyAmount(
        currency: 'USD',
        issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
        value: value,
      ).sublist(0, 8);
    }

    test('accepts exactly 16 significant digits', () {
      expect(
        valueBytes('1234567890123456'),
        _hexToBytes('d84462d53c8abac0'),
      );
      expect(
        valueBytes('0.1234567890123456'),
        _hexToBytes('d44462d53c8abac0'),
      );
    });

    test('accepts zeros past the 16th digit, which lose nothing', () {
      expect(
        valueBytes('10000000000000000'),
        _hexToBytes('d8838d7ea4c68000'),
      );
      expect(
        valueBytes('1000000000000000000'),
        _hexToBytes('d9038d7ea4c68000'),
      );
      expect(
        valueBytes('1.0000000000000000'),
        _hexToBytes('d4838d7ea4c68000'),
      );
      expect(
        valueBytes('0.10000000000000000'),
        _hexToBytes('d4438d7ea4c68000'),
      );
    });

    test('throws instead of silently dropping a non-zero 17th digit', () {
      for (final value in [
        '12345678901234567',
        '0.12345678901234567',
        '99999999999999999999',
      ]) {
        expect(
          () => valueBytes(value),
          throwsA(isA<XrplCryptoException>()),
          reason: value,
        );
      }
    });
  });

  group(
      'XrplAmountSerializer.encodeIssuedCurrencyAmount currency '
      'validation', () {
    test(
        'throws for a 3-character currency containing a non-ASCII '
        'character, instead of silently truncating it', () {
      expect(
        () => XrplAmountSerializer.encodeIssuedCurrencyAmount(
          currency: r'Ñ$€', // 3 "characters", but not all ASCII
          issuer: 'rvYAfWj5gh67oV6fW32ZzP3Aw4Eubs59B',
          value: '100',
        ),
        throwsA(isA<XrplCryptoException>()),
      );
    });
  });
}
