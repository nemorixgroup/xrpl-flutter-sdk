import 'package:flutter_test/flutter_test.dart';
import 'package:xrpl_flutter_sdk/src/connection/xrpl_connection.dart';
import 'package:xrpl_flutter_sdk/src/connection/xrpl_endpoint.dart';
import 'package:xrpl_flutter_sdk/src/crypto/xrpl_key_algorithm.dart';
import 'package:xrpl_flutter_sdk/src/transactions/xrpl_send_payment.dart';
import 'package:xrpl_flutter_sdk/src/wallet/xrpl_fund_test_wallet.dart';
import 'package:xrpl_flutter_sdk/src/wallet/xrpl_wallet.dart';

// Integration test: the full convenience pipeline (sendPayment, built
// on sendTransaction) against the real public Testnet server, using a
// freshly funded wallet. A fixed seed is deliberately not used: Testnet
// is reset from time to time, and an account that only existed on an
// earlier version of it would make this test fail for no real reason.
void main() {
  group('sendPayment against the real public Testnet server', () {
    test('sends a real payment in one call and confirms tesSUCCESS', () async {
      final connection = XrplConnection(XrplEndpoint.testnet);
      await connection.connect();
      addTearDown(connection.disconnect);

      final wallet = await fundTestWallet(connection);
      final destinationWallet = await XrplWallet.generate(
        algorithm: XrplKeyAlgorithm.ed25519,
      );

      final result = await sendPayment(
        connection,
        senderWallet: wallet,
        destinationAddress: destinationWallet.classicAddress,
        amountDrops: '1000000', // 1 XRP
      );

      expect(result['validated'], isTrue);
      final meta = result['meta'] as Map<String, dynamic>;
      expect(meta['TransactionResult'], 'tesSUCCESS');
    });
  });
}
