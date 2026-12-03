@Timeout(Duration(minutes: 3))
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:xrpl_flutter_sdk/xrpl_flutter_sdk.dart';

// Integration test: regression check for how autofill reads the
// account's Sequence. It reads it from the current ledger, so a
// transaction that was just validated must already be reflected in the
// next autofill. Reading a stale (validated-only) view would hand back
// a Sequence that was already used, and the next transaction would fail
// with tefPAST_SEQ.
void main() {
  group('autofill Sequence against the real public Testnet server', () {
    test(
      'sees the next Sequence right after each validated transaction',
      () async {
        final connection = XrplConnection(XrplEndpoint.testnet);
        await connection.connect();
        addTearDown(connection.disconnect);

        final sender = await fundTestWallet(connection);
        final receiver = await fundTestWallet(connection);

        XrplPayment payment() => XrplPayment(
              account: sender.classicAddress,
              destination: receiver.classicAddress,
              amountDrops: '1000000',
            );

        var expected = (await autofill(connection, payment())).sequence!;

        for (var i = 0; i < 4; i++) {
          final result = await sendTransaction(connection, payment(), sender);
          expect(result['validated'], isTrue);
          final meta = result['meta'] as Map<String, dynamic>;
          expect(meta['TransactionResult'], 'tesSUCCESS');

          expected += 1;
          final next = await autofill(connection, payment());
          expect(next.sequence, expected, reason: 'after payment ${i + 1}');
        }
      },
    );
  });
}
