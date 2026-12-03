import 'package:xrpl_flutter_sdk/src/transactions/values/xrpl_currency_amount.dart';

/// Shared checks for the amounts of AMM and DEX transactions.
///
/// This is internal: it is not exported from the package. Each check
/// throws an [ArgumentError] naming the offending parameter, so the
/// transaction models report the same errors as before they shared
/// this code.
class XrplAmountChecks {
  const XrplAmountChecks._();

  /// Requires [value] to be a positive amount: drops greater than zero
  /// for XRP, or a finite number greater than zero for an issued
  /// currency.
  ///
  /// Throws an [ArgumentError] named [name] otherwise.
  static void requirePositive(XrplCurrencyAmount value, String name) {
    _require(value, name, allowZero: false);
  }

  /// Requires [value] to be zero or more: drops of zero or more for
  /// XRP, or a finite number of zero or more for an issued currency.
  ///
  /// Only a few fields accept zero (for example the `Amount` of an
  /// `AMMWithdraw` in `tfOneAssetWithdrawAll` mode); everything else
  /// uses [requirePositive].
  ///
  /// Throws an [ArgumentError] named [name] otherwise.
  static void requireNonNegative(XrplCurrencyAmount value, String name) {
    _require(value, name, allowZero: true);
  }

  /// Requires [value] to be an amount of LP tokens: an issued currency
  /// (never XRP) with a positive value.
  ///
  /// Throws an [ArgumentError] named [name] otherwise.
  static void requireLpToken(XrplCurrencyAmount value, String name) {
    if (value.isXrp) {
      throw ArgumentError.value(
        value.drops,
        name,
        'must be an LP token (an issued currency), not XRP',
      );
    }
    requirePositive(value, name);
  }

  static void _require(
    XrplCurrencyAmount value,
    String name, {
    required bool allowZero,
  }) {
    final bool valid;
    if (value.isXrp) {
      final drops = BigInt.tryParse(value.drops!);
      valid = drops != null &&
          (allowZero ? drops >= BigInt.zero : drops > BigInt.zero);
    } else {
      final parsed = double.tryParse(value.value!);
      valid = parsed != null &&
          parsed.isFinite &&
          (allowZero ? parsed >= 0 : parsed > 0);
    }
    if (!valid) {
      throw ArgumentError.value(
        value.isXrp ? value.drops : value.value,
        name,
        allowZero ? 'must not be negative' : 'must be a positive amount',
      );
    }
  }
}
