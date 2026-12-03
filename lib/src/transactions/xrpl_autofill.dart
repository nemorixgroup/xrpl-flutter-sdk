import 'package:xrpl_flutter_sdk/src/connection/xrpl_connection.dart';
import 'package:xrpl_flutter_sdk/src/connection/xrpl_queries.dart';
import 'package:xrpl_flutter_sdk/src/exceptions/xrpl_connection_exception.dart';
import 'package:xrpl_flutter_sdk/src/transactions/xrpl_fee_strategy.dart';
import 'package:xrpl_flutter_sdk/src/transactions/xrpl_owner_reserve_cost_transaction.dart';
import 'package:xrpl_flutter_sdk/src/transactions/xrpl_transaction.dart';

/// Fills in [transaction]'s `sequence`, `fee`, and
/// `lastLedgerSequence` automatically, using [connection] to look up
/// the current, correct values - matching the behavior of the
/// official `xrpl.js` library's `autofill` method.
///
/// Reuses `accountInfo` (for the account's current `Sequence`) and
/// `fee` (for the current transaction cost and ledger index),
/// instead of duplicating either lookup.
///
/// The `Sequence` is read from the current (open) ledger, by asking
/// `account_info` for `ledger_index: "current"`, the same choice
/// `xrpl.js` and `xrpl-py` make for their own `autofill`. Leaving the
/// ledger out would make the result depend on the server that
/// answers: a server that only serves validated data can return a
/// `Sequence` that a transaction you just sent has already used, and
/// the next transaction then fails with `tefPAST_SEQ`. The open ledger
/// does not count transactions that are queued but not yet applied;
/// the SDK sends one transaction at a time, and if you need something
/// else, set `sequence` yourself.
///
/// [feeStrategy] selects which of the `fee` command's several
/// reported values to use; defaults to [XrplFeeStrategy.openLedger],
/// the official recommendation for reliable, prompt inclusion.
///
/// `lastLedgerSequence` is set to the current ledger index plus
/// [ledgerOffset] (default `20`, roughly 60-100 seconds at XRPL's
/// typical ~3-5 second ledger close time). The official "Reliable
/// Transaction Submission" documentation states `4` as the *minimum*
/// automated processes should use, not a recommended default - real
/// client libraries commonly use a larger buffer in practice (for
/// example, `ripple-lib`, `xrpl.js`'s predecessor, defaulted to `8`).
/// `20` was chosen after a real transaction expired with the bare
/// minimum of `4`, cutting it too close under genuine network
/// latency from the extra `accountInfo`/`fee` lookups this function
/// itself performs. Pass a smaller [ledgerOffset] (down to the
/// official minimum of `4`) if a faster, more deterministic
/// expiration is actually wanted. [ledgerOffset] must not be
/// negative - a negative value would produce a `lastLedgerSequence`
/// already behind the current ledger, guaranteeing the transaction
/// expires before it can even be submitted.
///
/// A transaction that implements [XrplOwnerReserveCostTransaction]
/// (for example `XrplAmmCreate`) does not use the `fee` command's
/// estimates for its `fee`. The official documentation requires such
/// a transaction to destroy at least the network's incremental owner
/// reserve, so `autofill` reads it from `server_state`
/// (`validated_ledger.reserve_inc`, in drops) and uses it as the
/// `fee`. For these transactions [feeStrategy] does not apply, and
/// the network's load scaling is not applied either; under heavy load
/// the server may ask for more, in which case pass your own `fee`.
///
/// Any field already set on [transaction] is left as-is - `autofill`
/// only fills in what's missing, the same behavior `xrpl.js`
/// documents for its own `autofill`.
///
/// Throws an [XrplConnectionException] if [ledgerOffset] is negative,
/// if not connected, if either request times out, if the server
/// returns an error, or if the server's response for `Sequence`,
/// `drops`, `ledger_current_index`, or (for owner-reserve
/// transactions) `reserve_inc` doesn't have the expected shape
/// (defensive checks against a malformed response, not expected in
/// practice from a real XRPL server).
///
/// Example:
/// ```dart
/// final payment = XrplPayment(
///   account: wallet.classicAddress,
///   destination: 'rSomeRecipientAddress...',
///   amountDrops: '10000000',
/// );
/// final ready = await autofill(connection, payment);
/// print(ready.sequence); // no longer null
/// ```
///
/// See:
/// https://xrpl.org/docs/concepts/transactions/reliable-transaction-submission
/// and
/// https://xrpl.org/docs/concepts/transactions/transaction-cost
Future<T> autofill<T extends XrplTransaction>(
  XrplConnection connection,
  T transaction, {
  XrplFeeStrategy feeStrategy = XrplFeeStrategy.openLedger,
  int ledgerOffset = 20,
}) async {
  if (ledgerOffset < 0) {
    throw XrplConnectionException(
      'ledgerOffset must not be negative, got $ledgerOffset',
    );
  }

  final sequence = transaction.sequence ??
      await _lookUpSequence(connection, transaction.account);

  final String feeValue;
  final int? lastLedgerSequence;
  if (transaction.fee != null && transaction.lastLedgerSequence != null) {
    feeValue = transaction.fee!;
    lastLedgerSequence = transaction.lastLedgerSequence;
  } else {
    final feeInfo = await fee(connection);

    final dropsRaw = feeInfo['drops'];
    if (dropsRaw is! Map<String, dynamic>) {
      throw const XrplConnectionException(
        'Unexpected fee response shape: missing or invalid "drops" field.',
      );
    }
    if (transaction.fee != null) {
      feeValue = transaction.fee!;
    } else if (transaction is XrplOwnerReserveCostTransaction) {
      feeValue = await _lookUpOwnerReserveDrops(connection);
    } else {
      feeValue = _feeFor(feeStrategy, dropsRaw);
    }

    final currentLedgerRaw = feeInfo['ledger_current_index'];
    if (currentLedgerRaw is! int) {
      throw const XrplConnectionException(
        'Unexpected fee response shape: missing or invalid '
        '"ledger_current_index" field.',
      );
    }
    lastLedgerSequence =
        transaction.lastLedgerSequence ?? currentLedgerRaw + ledgerOffset;
  }

  return transaction.copyWith(
    sequence: sequence,
    fee: feeValue,
    lastLedgerSequence: lastLedgerSequence,
  ) as T;
}

Future<int> _lookUpSequence(XrplConnection connection, String account) async {
  final accountData = await accountInfo(
    connection,
    account,
    ledgerIndex: 'current',
  );
  final sequenceRaw = accountData['Sequence'];
  if (sequenceRaw is! int) {
    throw const XrplConnectionException(
      'Unexpected account_info response shape: missing or invalid '
      '"Sequence" field.',
    );
  }
  return sequenceRaw;
}

/// Reads the incremental owner reserve, in drops, from `server_state`.
///
/// This is the transaction cost of the transaction types that must
/// destroy at least that reserve (see
/// [XrplOwnerReserveCostTransaction]).
Future<String> _lookUpOwnerReserveDrops(XrplConnection connection) async {
  final state = await serverState(connection);

  final validatedRaw = state['validated_ledger'];
  if (validatedRaw is! Map<String, dynamic>) {
    throw const XrplConnectionException(
      'Unexpected server_state response shape: missing or invalid '
      '"validated_ledger" field.',
    );
  }

  final reserveRaw = validatedRaw['reserve_inc'];
  if (reserveRaw is! int || reserveRaw <= 0) {
    throw const XrplConnectionException(
      'Unexpected server_state response shape: missing or invalid '
      '"reserve_inc" field.',
    );
  }
  return reserveRaw.toString();
}

String _feeFor(XrplFeeStrategy strategy, Map<String, dynamic> drops) {
  final fieldName = switch (strategy) {
    XrplFeeStrategy.openLedger => 'open_ledger_fee',
    XrplFeeStrategy.minimum => 'minimum_fee',
    XrplFeeStrategy.median => 'median_fee',
    XrplFeeStrategy.base => 'base_fee',
  };
  final value = drops[fieldName];
  if (value is! String) {
    throw XrplConnectionException(
      'Unexpected fee response shape: missing or invalid "$fieldName" field.',
    );
  }
  return value;
}
