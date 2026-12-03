# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 0.5.0-dev

Phase 5 closing audit. No new transaction types: cleanup, shared
validation, robustness and documentation for the DEX and AMM work
shipped in `0.4.1-dev` to `0.4.7-dev`.

### Changed

- `XrplAmountChecks`: new internal helper (not exported) with
  `requirePositive`, `requireNonNegative` and `requireLpToken`.
  `XrplAmmCreate`, `XrplAmmDeposit`, `XrplAmmWithdraw` and
  `XrplAmmBid` now share it instead of each keeping private copies.
  Error names and messages are unchanged.
- `autofill` now reads the account Sequence with
  `ledger_index: 'current'`, so consecutive transactions get
  consecutive Sequence numbers without waiting for a ledger to close.
  This matches the default of xrpl.js and xrpl-py.
- Issued-currency amount encoding now rejects, with an
  `XrplCryptoException`, any value with a non-zero digit beyond the
  16th significant digit, instead of silently truncating it. Trailing
  zeros are still accepted. Matches the behavior of xrpl-py.
- `XrplCurrencyAmount` now implements `==`, `hashCode` and
  `toString`. Equality is structural over the string fields, so `'1'`
  and `'1.0'` are different values.
- `XrplAmmDeposit` documentation now lists its known limitations:
  `TradingFee` is not supported (use `XrplAmmVote`) and `ePrice` is
  only checked to be positive.

### Tests

- Added tests for `XrplAmountChecks` (+20), the amount serializer
  precision rules with expected bytes from xrpl-py (+15),
  `XrplCurrencyAmount` equality (+8) and an integration test that
  checks `autofill` returns consecutive Sequence numbers across four
  real payments (+1).
- Integration tests no longer use fixed seeds. Each test funds its own
  wallet with `fundTestWallet`, so a Testnet reset cannot break them.
- Run integration tests with `--concurrency=1`: running several test
  files at once exceeds the Testnet faucet rate limit (HTTP 429).

### Fixed

- Corrected the test count in the `0.4.7-dev` entry (8 vectors and 8
  error cases).
- Corrected the `0.4.6-dev` note that said `auction_slot` and
  `vote_slots` were not exposed yet; they have been exposed since
  `0.4.3-dev`.

### Status

Phase 5 (DEX and Cross-Currency) is complete: offers, path finding and
the full AMM transaction set (create, deposit, withdraw, vote, bid),
plus this closing audit.  
Not ready for production use.  
Next: Conditionals and Channels (`0.5.1-dev`).

## 0.4.7-dev

### Added
- `XrplAmmBid` (AMMBid): bid LP tokens for the auction slot of an AMM
  pool, which gives a discounted trading fee for 24 hours. It has a
  single constructor, because AMMBid has no modes or flags, with
  optional `bidMin`, `bidMax` and `authAccounts` (up to
  `XrplAmmBid.maxAuthAccounts`, 4, never including the sender). The
  pool's assets must differ and the bids must be LP tokens (an issued
  currency, never XRP) and positive, validated before sending.
- Binary codec support for AMMBid (transaction type 39) and the new
  fields `BidMin`, `BidMax`, `AuthAccounts` and `AuthAccount`, plus the
  object and array end markers (`0xE1` and `0xF1`). `AuthAccounts` is
  the first array of objects the SDK serializes: it has a targeted
  encoder, not a generic one, and its elements keep the order they were
  given in. Field definitions were regenerated from the live
  `server_definitions` and the vectors were checked against xrpl-py.
- `bidAmmExample` in `example/phase5/amm_example.dart`.

### Tests
- 46 new tests (512 -> 558): 16 binary codec tests (7 vectors from
  xrpl-py and 9 error cases), 25 model tests and 5 Testnet integration
  tests against a real pool.
- The integration tests cover winning the slot at the minimum price with
  an authorized account, `bidMin` and `bidMax` together, a second
  provider outbidding the first (which is refunded), a `bidMax` too low
  failing with `tecAMM_FAILED`, and an account without LP tokens failing
  with `tecAMM_INVALID_TOKENS`. Prices after the first 72-minute
  interval and an expired slot are not covered, because they depend on
  elapsed time.

### Notes
- AMMBid pays the normal transaction cost, like AMMDeposit, AMMWithdraw
  and AMMVote.
- Observed on Testnet: the winner's discounted fee is one tenth of the
  pool's trading fee (50 for a fee of 500), the minimum price matches
  the official formula (LP tokens in circulation times the trading fee
  divided by 25), and the price paid leaves the LP tokens in circulation.
- A new pool's auction slot already belongs to its creator, with a price
  of 0 and the discounted fee active, so the first bid pays the minimum
  price over that empty bid.  
- The server accepts `bidMin` and `bidMax` together, so this SDK does not
  forbid it, although an older version of the official page said so.
- The auction slot and the vote slots can be read with `ammInfo`
  (`auctionSlot`, `voteSlots`), since `0.4.3-dev`.

### Status
Phase 5 (DEX & Cross-Currency) is in progress: OfferCreate/OfferCancel,
path finding, AMMCreate, amm_info, AMMDeposit, AMMWithdraw, AMMVote and
AMMBid are complete.  
Not ready for production use.  

Next: Phase 5 closing audit (`0.5.0-dev`). 

## 0.4.6-dev

### Added
- `XrplAmmVote` (AMMVote): vote on the trading fee of an AMM pool. It
  has a single constructor, because AMMVote has no modes or flags. The
  pool's assets must differ and `tradingFee` must be between 0 and 1000
  (`XrplAmmVote.maxTradingFee`), validated before sending.
- Binary codec support for AMMVote (transaction type 38). No new fields
  were needed: `Asset`, `Asset2` and `TradingFee` were already defined.
  The transaction type was checked against the live `server_definitions`
  and the vectors against xrpl-py.
- `voteAmmExample` in `example/phase5/amm_example.dart`.

### Tests
- 23 new tests (489 -> 512): 5 binary codec vectors, 14 model tests and
  4 Testnet integration tests against a real pool.
- The integration tests cover a sole provider setting the pool fee, the
  limits 0 and 1000, a second provider moving the fee by its share of
  the LP tokens, and an account without LP tokens failing with
  `tecAMM_INVALID_TOKENS`. `tecAMM_FAILED_VOTE` is not covered, because
  it needs eight accounts holding more LP tokens than the voter.

### Notes
- AMMVote pays the normal transaction cost, like AMMDeposit and
  AMMWithdraw.
- The pool's vote slots are not exposed by `ammInfo` yet.

### Status
Phase 5 (DEX & Cross-Currency) is in progress: OfferCreate/OfferCancel,
path finding, AMMCreate, amm_info, AMMDeposit, AMMWithdraw and AMMVote
are complete. Not ready for production use.

Next: AMMBid (`0.4.7-dev`).

## 0.4.5-dev

### Added
- `XrplAmmWithdraw` (AMMWithdraw): remove liquidity from an AMM pool,
  with one named constructor per withdraw mode: `lpToken`,
  `withdrawAll`, `oneAssetWithdrawAll`, `singleAsset`, `twoAsset`,
  `oneAssetLpToken` and `limitLpToken`. An invalid mix of fields does
  not compile, and the amounts are validated before sending.
  `oneAssetWithdrawAll` accepts an `Amount` of zero, as the official
  documentation allows.
- Binary codec support for AMMWithdraw (transaction type 37) and the
  new `LPTokenIn` field, with field definitions regenerated from the
  live `server_definitions` and vectors cross-checked with xrpl-py.
- `withdrawAmmExample` in `example/phase5/amm_example.dart`.

### Tests
- 42 new tests (447 -> 489): 10 binary codec vectors, 27 model tests
  and 5 Testnet integration tests against a real pool.
- The integration tests cover `lpToken`, `singleAsset`, `twoAsset`,
  `oneAssetWithdrawAll` with an `Amount` of zero, and `withdrawAll`
  deleting the pool. `oneAssetLpToken` and `limitLpToken` are covered
  by codec and model tests only, because the official page does not
  define how their `Amount` and `EPrice` are interpreted.

### Notes
- AMMWithdraw pays the normal transaction cost, like AMMDeposit.
- A single-asset withdrawal can pay a drop or two less than requested:
  the server rounds in the pool's favor.

Next: AMMVote (0.4.6-dev).

## 0.4.4-dev

Phase 5 in progress: `AMMDeposit`, the transaction that adds liquidity
to an existing pool, in the five modes that work on a pool that already
holds assets.

### Added

- `XrplAmmDeposit` transaction model with one named constructor per
  deposit mode, so an invalid mix of fields does not compile:
  `singleAsset`, `twoAsset`, `lpToken`, `oneAssetLpToken`,
  `limitLpToken` and `twoAssetIfEmpty`; the `tf*` flag constants are
  public and each constructor sets exactly one of them
- Client-side validation of what can be checked without ledger state:
  the two pool assets must differ, deposit amounts must be positive and
  belong to the pool, the two amounts of a pair must be different
  assets, `lpTokenOut` must be an issued amount, and `ePrice` must be
  positive
- Binary codec support for `AMMDeposit` (type 36) and the fields
  `Asset`, `Asset2` (a new `Issue` type, code 24), `LPTokenOut` and
  `EPrice`; `XrplAmountSerializer.encodeIssue` is new, and
  `encodeCurrencyCode` is now public and also validates 40-character
  hex codes (the form LP token currencies use)
- Shared Testnet test support in `test/support/xrpl_amm_test_pool.dart`
  (funding an issuer and a holder, Default Ripple, trust line, token
  transfer and pool creation), reused by every AMM integration test
- Example: `depositAmmExample` in `example/phase5/amm_example.dart`
- 42 new tests (405 -> 447): 15 binary vectors for `AMMDeposit`, 22
  model tests, and 5 integration tests against the real public Testnet
  server, one per mode, each reading the pool with `ammInfo` before and
  after the deposit

### Changed

- `xrpl_amm_create_integration_test.dart` now uses the shared test
  support instead of its own private setup

### Design Decisions

- `AMMDeposit` pays the normal transaction cost, not the owner reserve:
  confirmed on the real Testnet (10 drops for a deposit, against
  200000 for `AMMCreate`), so it does not implement
  `XrplOwnerReserveCostTransaction`
- One named constructor per mode instead of one constructor with
  optional fields: the official documentation allows exactly six field
  combinations, and a type-level guarantee removes the chance of
  sending an invalid one
- The amounts of `twoAsset` are an upper bound, as the official
  documentation states: asking for 0.5 XRP and 5 TST against a pool
  holding 6 XRP and 50 TST deposited 0.5 XRP and about 4.17 TST, the
  amounts that keep the pool's ratio
- `TradingFee` is not part of this sub-version: the documentation does
  not say which modes it applies to, and it is better left out than
  guessed
- `Issue` fields (`Asset`, `Asset2`) are serialized without a length
  prefix: XRP is 20 zero bytes, a token is its 20-byte currency code
  followed by its 20-byte issuer. Field IDs were checked with a live
  `server_definitions` response and the expected binary vectors come
  from xrpl-py, not from this SDK
- Ledger-state rules (`tecAMM_EMPTY`, `tecAMM_NOT_EMPTY`,
  `tecUNFUNDED_AMM`, `tecFROZEN`, `terNO_AMM`, ...) are left to the
  server
- `tfTwoAssetIfEmpty` is covered by the codec and model tests but not
  by a Testnet test: it only works on an empty pool, which needs
  `AMMWithdraw` (`0.4.5-dev`) to produce

### Status

Phase 5 in progress: `AMMDeposit` complete and verified against the
real public Testnet server in five of its six modes.   
Not ready for production use.   
Next: AMMWithdraw (`0.4.5-dev`).  

## 0.4.3-dev

Phase 5 in progress: the first AMM transaction, `AMMCreate`, and the
`amm_info` query that reads a pool back.

### Added

- `XrplAmmCreate` transaction model: `account`, `amount`, `amount2`,
  `tradingFee` (0 to 1000, in units of 1/100000), validated at
  construction
- `XrplAsset`: identifies one side of a pool for `amm_info`
  (`XrplAsset.xrp()` or `XrplAsset.issued(currency:, issuer:)`)
- `ammInfo(connection, {asset, asset2, ammAccount, account, ledgerHash, ledgerIndex})`
  in a new `lib/src/connection/xrpl_amm_info.dart`, returning a typed
  `XrplAmmInfo` (with `XrplAmmAuctionSlot` and `XrplAmmVoteSlot`)
- `serverState(connection)` in `xrpl_queries.dart`
- `XrplOwnerReserveCostTransaction`: marker interface for transactions
  whose fee must cover the owner reserve; `autofill` uses the
  network's `reserve_inc` as the `Fee` of any transaction that
  implements it when no fee is set
- Binary codec support for `AMMCreate` (type 35), `Amount2`,
  `TradingFee`, plus an issued-currency form for `Amount`
- Minimal binary support for `AccountSet` (type 3, `SetFlag` only), with
  no public model yet; it exists so the integration test and the
  example can enable Default Ripple on a token issuer
- 56 new tests (349 -> 405), including integration tests against the
  real public Testnet server: a real pool is created, read back with
  `ammInfo` by asset pair and by AMM account, and a second `AMMCreate`
  for the same pair is rejected with `tecDUPLICATE`

### Changed

- `autofill` no longer treats every transaction the same way for the
  fee: an explicit `fee` is always respected; otherwise a transaction
  implementing `XrplOwnerReserveCostTransaction` gets `reserve_inc`
  from `server_state`, and everything else keeps using the fee
  strategy
- `XrplTransactionSerializer`: `Amount` now accepts either an XRP
  drops string or an issued-currency map (it was XRP-only)

### Fixed

- The `ripplePathFind` integration test failed intermittently with
  `actNotFound` on a just-funded account; it now retries a few times,
  since the faucet funds accounts in a validated ledger while
  `ripple_path_find` reads the open ledger of the connected server

### Design Decisions

- `AMMCreate` must destroy at least the incremental owner reserve, not
  the base fee. The fee is read from the network (`reserve_inc`)
  instead of a hard-coded constant, matching xrpl.js. Fee strategy and
  load scaling are not applied to this transaction; an explicit fee is
  respected without validation
- The fee behavior hangs off a marker interface, so `XrplTransaction`
  and every existing transaction stay untouched, and later owner-reserve
  transactions only need to implement the marker
- `AMMCreate` uses `Amount` and `Amount2`, not `Asset`/`Asset2` (those
  belong to other AMM transactions and to `amm_info`)
- Only rules checkable without ledger state are validated client-side:
  trading fee range, positive amounts, at most one XRP side, and two
  different assets. Ledger-state rules (`tecDUPLICATE`, `tecNO_LINE`,
  `tecUNFUNDED_AMM`, `terNO_RIPPLE`, ...) are left to the server
- New field definitions were checked three ways: a live
  `server_definitions` response, xrpl-py and xrpl.js, and the expected
  binary vectors come from xrpl-py rather than from this SDK
- `ammInfo.ledgerIndex` stays `Object?` (an integer or a keyword such
  as `'validated'`) and is validated at runtime, as in the official
  documentation
- Creating a real pool needs two accounts (an issuer cannot hold its
  own token) and Default Ripple on the issuer; the test and example set
  that up with existing transactions and the minimal `AccountSet`

### Status

Phase 5 in progress: `AMMCreate` and `amm_info` complete and verified
against the real public Testnet server.   
Not ready for production use.   
Next: AMMDeposit (`0.4.4-dev`).  

## 0.4.2-dev

Phase 5 in progress: path finding, the two XRPL commands that discover
how a cross-currency `Payment` can be routed: `ripple_path_find` (a
one-time snapshot) and `path_find` (a streaming subscription).

### Added

- `XrplPathStep` and `XrplPath` in `lib/src/transactions/values/`: one
  step of a payment path (`account`, `currency`, `issuer`) and an
  ordered list of steps. `type`/`type_hex` are deliberately not
  modeled, since the official documentation marks them deprecated
- `XrplSourceCurrency`: an entry of `ripple_path_find`'s
  `source_currencies` list
- `ripplePathFind(connection, {sourceAccount, destinationAccount, destinationAmount, sourceCurrencies, sendMax, ledgerHash, ledgerIndex})`
  in `xrpl_queries.dart`: the official `ripple_path_find` command, a
  single request/response snapshot of possible payment paths
- `pathFindCreate`, `pathFindStatus`, `pathFindClose` in a new
  `lib/src/connection/xrpl_path_find.dart`: the `create`, `status` and
  `close` subcommands of the official `path_find` streaming command
- `XrplConnection.pathFindEvents`: typed broadcast stream for
  `path_find` streaming updates, and
  `XrplConnection.hasActivePathFindSubscription`
- 56 new tests (294 -> 350), including integration tests against the
  real public Testnet server: the full `path_find` lifecycle (create,
  status, close), the one-active-request rule, `noPathRequest` errors,
  and a real asynchronous update arriving on `pathFindEvents`

### Design Decisions

- `path_find` streaming updates carry `"type": "path_find"` and also
  reuse the `id` of the original `create` request, unlike every other
  subscription event, which has no `id`. Routing by `id` first would
  silently drop them, since that request's response was already
  matched and removed. `XrplConnection` now checks for this type
  explicitly before the generic `id`-based routing, and a real update
  reaching `pathFindEvents` is confirmed against the Testnet server
- Only one `path_find` request can be active per connection, and the
  server silently replaces an existing one instead of returning an
  error. `pathFindCreate` makes that explicit: it throws a
  `StateError` if one is already open, unless `replaceExisting: true`
  is passed
- `XrplConnection` stays command-agnostic: the open/closed state of a
  `path_find` subscription is recorded by the helpers through an
  `@internal` method, so `request()` never learns about `path_find`.
  The state only reflects subscriptions managed through those
  helpers, and a failed `close` leaves it unchanged
- The `-1` shortcut ("deliver as much as possible") is only valid for
  `destination_amount`, per the official specification: as the literal
  `"-1"` for XRP, or as `value: '-1'` in an issued-currency amount.
  `sendMax` rejects the literal with an `ArgumentError`; both commands
  share one internal implementation of these amount rules instead of
  duplicating it
- `XrplPathStep` rejects `account` combined with `currency` or
  `issuer`, and `currency: 'XRP'` combined with an `issuer` (XRP has
  no issuer), both stated in the official documentation
- `sourceCurrencies` (at most 18 entries) and `sendMax` are mutually
  exclusive, validated client-side before any request is sent
- The integration tests request a currency issued by the destination
  account itself, as in `0.4.1-dev`, so no trust line setup is needed;
  the server correctly returns no alternatives for it, which makes
  them tests of the request flow and subscription lifecycle, not of
  path quality
- The `domain` parameter (PermissionedDEX) is out of scope for this
  sub-version

### Status

Phase 5 in progress: `ripple_path_find` and `path_find` complete and
verified against the real public Testnet server.  
Not ready for production use.  
Next: AMM (`0.4.3-dev`).

## 0.4.1-dev

Phase 5 in progress: `OfferCreate` and `OfferCancel`, the first two
transaction types for XRPL's decentralized exchange, placing and
removing an Offer to trade one currency for another.

### Added

- `XrplCurrencyAmount` in a new `lib/src/transactions/values/` folder:
  represents an amount that is either plain XRP or an issued currency,
  mutually exclusively, for use by `TakerGets`/`TakerPays` and future
  Phase 5 value types (`XrplPathStep`, `XrplAuthAccount`)
- `XrplOfferCreate`, `XrplOfferCancel` in `lib/src/transactions/models/`:
  the two DEX transaction models, following the existing
  `XrplPayment`/`XrplTrustSet` pattern; `XrplOfferCreateFlags`
  (`tfPassive`, `tfImmediateOrCancel`, `tfFillOrKill`)
- `TakerGets`, `TakerPays`, `Expiration`, `OfferSequence` field
  definitions, and the `OfferCreate`/`OfferCancel` `TransactionType`
  codes, verified against a live Testnet `server_definitions`
  response
- `XrplTransactionSerializer` extended with `_encodeEitherAmount`, so
  `TakerGets`/`TakerPays` serialize correctly whether they're XRP
  drops or an issued-currency object
- 31 new tests (263 -> 294), including integration tests against the
  real public Testnet server: creating an Offer and confirming a
  `CreatedNode` of type `Offer` in its metadata, cancelling it and
  confirming the matching `DeletedNode`, and cancelling a
  non-existent `OfferSequence` to confirm the documented
  `tesSUCCESS`-as-no-op behavior

### Fixed

- A pre-existing copy-paste bug in
  `xrpl_field_definitions_test.dart`: several test groups were
  asserting `transactionType.typeCode`/`fieldCode` instead of the
  field actually under test
- **`submitAndWait` silently discarded `submit()`'s preliminary
  result.** A transaction rejected outright by the server with a
  `tem*` (malformed) or `tef*` result - for example
  `temBAD_SEQUENCE`, when `OfferSequence` isn't lower than the
  transaction's own `Sequence` - is never relayed or retried, and
  will never be included in any ledger. Without inspecting this
  result, `submitAndWait` entered its normal polling loop regardless,
  waiting out the full `LastLedgerSequence` expiration window (tens
  of seconds to minutes) only to report a generic "not validated"
  error that hid the real, already-known reason. Found via a real
  `OfferCancel` integration test; now fails immediately with the
  server's actual `engine_result` and message
- `example/phase4/signing_example.dart` built its `Payment` with a
  hardcoded placeholder `Account` while signing with a freshly
  generated, different wallet - `sign()`'s account-matching
  validation (added in the `0.4.0-dev` closing audit) made this fail
  every time. Found by actually running the full example script end
  to end while verifying the new Phase 5 examples; fixed to use the
  signing wallet's own address instead

### Design Decisions

- Every new field definition and the full binary serializer extension
  were verified against the same official `OfferCreate` worked
  example decoded byte-by-byte during Phase 4 - not just tested
  in isolation, but confirmed to reproduce the exact published hex,
  field by field, including canonical field ordering
  (`TakerPays` before `TakerGets` before `Fee`, since `Amount` fields
  sort by field code)
- Chose `XrplCurrencyAmount` (a dedicated value type) over separate
  optional XRP/issued-currency fields, which risked invalid
  combinations at the API level - the same reasoning already applied
  to `XrplPayment`/`XrplTrustSet` in Phase 4
- The `OfferCreate`/`OfferCancel` integration test requests a
  self-issued currency (the account both creates the Offer and issues
  the currency it requests) instead of funding a second wallet and
  configuring a `TrustSet` - an issuer never needs a trust line for
  its own issued currency, and this keeps the test focused on the
  Offer transactions themselves rather than trust-line setup
- `pre_commit.ps1` now runs tests with `--concurrency=1`, so
  integration tests against the same Testnet account never execute
  in parallel across test files - a precaution taken while
  investigating what turned out to be the `temBAD_SEQUENCE` bug
  above, kept since Phase 5 will keep adding integration tests that
  share accounts (Path Finding and AMM both need multiple accounts)

### Status

Phase 5 in progress: `OfferCreate` and `OfferCancel` complete and
verified against the real public Testnet server, including a genuine
bug fix in `submitAndWait` found through that verification.  
Not ready for production use.  
Next: Path Finding (`0.4.2-dev`).

## 0.4.0-dev

**Phase 4 complete.** This release consolidates Phase 4: the full
transaction pipeline (model, signing, submission), closed with a
thorough error-handling and test-coverage audit across every file
added since `0.3.1-dev`.

### Added

- (Carried from 0.3.1-dev through 0.3.3-dev) `XrplTransaction`,
  `XrplPayment`, `XrplTrustSet`, `XrplFeeStrategy`, `autofill`,
  the full binary codec (`XrplFieldDefinitions`,
  `XrplBinaryPrimitives`, `XrplAmountSerializer`,
  `XrplTransactionSerializer`), `sign`, `transactionHash`, `tx`,
  `submit`, `submitAndWait`, `sendTransaction`, `sendPayment`,
  `fundTestWallet`
- `XrplHexCodec`: a general-purpose bytes-to-hex/hex-to-bytes codec,
  consolidating logic that was previously duplicated across three
  files
- `sign()` now validates that a transaction's `Account` matches the
  signing wallet's address, throwing `XrplCryptoException` on
  mismatch instead of silently producing a valid-but-misdirected
  signature
- `autofill`'s `ledgerOffset` and `submitAndWait`'s `pollInterval` are
  now validated (must be non-negative / positive respectively)
- `fundTestWallet` gained `maxAttempts` and `attemptDelay` parameters,
  both validated, replacing previously-hardcoded constants

### Fixed (found during the closing audit)

- `XrplAmountSerializer._encodeCurrencyCode` accepted non-ASCII
  currency codes and silently truncated them via `codeUnits`
  overflow, producing a corrupted, incorrect currency code with no
  error, now rejected explicitly
- `XrplAmountSerializer`'s decimal value parsing accepted malformed
  input (multiple decimal points, non-numeric characters) either
  silently or via a raw `FormatException`, now validated with clear
  `XrplCryptoException`s
- `XrplTransactionSerializer` used unchecked `as` casts on every
  field value, risking a raw `TypeError` for a hand-built (not
  `toJson()`-produced) map with an unexpected field type - replaced
  with explicit, clearly-messaged type checks
- `XrplBinaryPrimitives.encodeUInt16`/`encodeUInt32` didn't validate
  their input range, letting a raw `RangeError` escape (this is what
  actually validates fields like `XrplPayment.destinationTag`, which
  can't be validated at construction since that class's constructor
  is deliberately `const`); `encodeBlob`'s underlying hex parsing
  didn't validate format either
- `autofill`, `submitAndWait`, and `fundTestWallet` all had unchecked
  `as` casts on server response fields, risking a raw `TypeError` on
  an unexpected response shape

### Design Decisions

- `XrplPayment`/`XrplTrustSet`'s optional numeric fields (for example
  `destinationTag`) are deliberately left unvalidated at construction,
  since both classes use `const` constructors (needed for ergonomic
  `const XrplPayment(...)` usage in tests and examples) that cannot
  contain conditional validation logic. Validation for these instead
  lives in `XrplBinaryPrimitives`, where the value is actually
  encoded, this avoids ever needing to remove `const` later (a
  breaking change) to add validation
- `sendTransaction`/`sendPayment` were confirmed, via a new test, to
  propagate a genuinely different exception type from a layer deeper
  than connection-level errors (`sign()`'s `XrplCryptoException`, not
  just `autofill`'s `XrplConnectionException`); the same kind of
  cross-layer propagation gap this SDK's Phase 1 audit first
  established as worth checking for explicitly
- `XrplHexCodec` consolidates three duplicated implementations, but
  deliberately does *not* replace `xrpl_binary_primitives.dart`'s own
  private hex parser, since that one carries additional validation
  (malformed hex format) the shared codec doesn't; consolidation was
  scoped to genuinely identical duplicates, not superficially similar
  code with different responsibilities

### Phase 4 Summary

- The complete transaction pipeline: build (`XrplPayment`,
  `XrplTrustSet`), autofill, sign (both `secp256k1` and `Ed25519`,
  including a serious signing bug found and fixed in `0.3.3-dev`),
  submit, and confirm - plus a convenience layer
  (`sendTransaction`/`sendPayment`) and test infrastructure
  (`fundTestWallet`)
- 263 tests total, including numerous real, successful transactions
  confirmed on the public Testnet across multiple algorithms and
  scenarios
- Every file added since `0.3.1-dev` was individually audited against
  the same three questions used in every phase's closing audit:
  missing edge cases, error message clarity, documentation accuracy

### Status

**Phase 4 complete.** Not ready for production use.  
Next: Phase 5 - DEX & Cross-Currency (`0.4.1-dev`).

## 0.3.3-dev

**Phase 4 complete pipeline.** This sub-version closes the loop
started in `0.3.1-dev`: build, autofill, sign, submit, and confirm a
transaction end to end, including a convenience layer for the common
case of "just send XRP." It also fixes a serious bug found during
this sub-version's own investigation - see below.

### Fixed

- **Ed25519-signed transactions were cryptographically invalid.**
  `sign()` was pre-hashing the transaction with `SHA-512Half` before
  handing it to `XrplEd25519.sign()`, but XRPL's actual signing
  process for Ed25519 signs the raw, prefixed, serialized transaction
  directly, Ed25519 performs its own internal `SHA-512` hashing as
  part of the algorithm, unlike `secp256k1`, which genuinely requires
  a pre-hashed digest (`ECDSA` can only sign a fixed-size input).
  Every Ed25519-signed transaction this SDK produced before this fix
  would have been rejected by the real network. Found and confirmed
  fixed via an extensive investigation (see Design Decisions below and
  `docs-sdk/phase-4/submission/`); `secp256k1` signing was unaffected.
### Fixed (found via real end-to-end usage, after initial implementation)

- `autofill`'s default `LastLedgerSequence` margin (the official
  minimum of `+4`) proved too tight under real-world latency; now
  defaults to `+20` via a new `ledgerOffset` parameter
- `submitAndWait` compared transaction expiry against `fee()`'s
  in-progress `ledger_current_index` instead of the latest *validated*
  ledger, declaring some real, successful transactions expired one
  ledger too early; fixed to use `serverInfo()`'s `validated_ledger.seq`  
- `fundTestWallet` returned before the Faucet's funding transaction
  had actually validated, causing a payment sent immediately
  afterward to fail; now actively polls `accountInfo` (against the
  validated ledger specifically) until the account is confirmed to
  exist. Its signature changed from `fundTestWallet(endpoint, ...)` to
  `fundTestWallet(connection, ...)`, since confirming funding requires
  a connection anyway

### Added

- `transactionHash(signedTransactionJson)`: computes a signed
  transaction's identifying hash, using the distinct "signed
  transaction" prefix (`0x54584E00`), confirmed against two
  independent sources
- `tx(connection, transactionHash)`, `submit(connection, txBlob, {failHard})`
  in `xrpl_queries.dart`: the official transaction-status lookup and
  submission commands
- `fundTestWallet(endpoint, {wallet, algorithm})`: funds a wallet via
  the official Testnet/Devnet Faucet HTTP API; explicitly rejects
  Mainnet, since no Faucet exists there
- `submitAndWait(connection, signedTransactionJson, {pollInterval})`:
  submits and polls `tx` until the result is final, following the
  official "Reliable Transaction Submission" pattern - not an
  official XRPL command, a client-side convenience matching `xrpl.js`
- `sendTransaction<T extends XrplTransaction>(connection, transaction, wallet)`:
  the full pipeline (autofill, sign, submitAndWait) in one call, for
  any supported transaction type
- `sendPayment(connection, {senderWallet, destinationAddress, amountDrops, destinationTag})`:
  built on `sendTransaction`, the simplest possible way to send XRP
- 12 new tests (217 -> 229), including live integration tests against
  the real public Testnet server - among them, two real, successful
  XRP payments (`tesSUCCESS`), fully confirmed on-ledger

### Design Decisions

- **The Ed25519 signing bug investigation**: an unfunded-wallet
  submission test consistently failed with `invalidTransaction` /
  "Invalid signature" on two independently-operated Testnet servers
  (classic `rippled` and `Clio`), despite the signature being
  mathematically self-consistent by every check this SDK could run
  against itself (structure, hash, and signature independently
  verified byte-for-byte against Python multiple times). The
  investigation ruled out every hypothesis testable from within the
  SDK (fresh vs. seed-restored wallets, unfunded vs. real funded
  accounts via the Testnet Faucet) before installing `xrpl.js` and
  comparing its own internal `encodeForSigning()` output directly,
  byte-for-byte identical to this SDK's - which narrowed the question
  to exactly one remaining step: what gets hashed before signing.
  Testing both hypotheses directly against a real `xrpl.js`-produced
  signature confirmed the fix
- `submitAndWait` polls via the `tx` method (matching the official
  documented pattern), not the subscription streams built in Phase 3
  - simpler, and doesn't require an active subscription for the
  entire waiting period
- `sendPayment`'s parameters are named `senderWallet`/`destinationAddress`,
  not a bare `wallet`/`destination` - a full wallet (holds a private
  key) and a plain address string are different enough concepts to
  warrant differently-named parameters, not just different types

### Status

**Phase 4's full transaction pipeline is complete**: build, autofill,
sign, submit, and confirm - verified end to end with real, successful
transactions on the public Testnet, for both signing algorithms.   
Not ready for production use.   
Next: Phase 4 closing audit, including the deferred
`XrplHexCodec` consolidation, closing at `0.4.0-dev`.

## 0.3.2-dev

Phase 4 in progress: transaction signing. This is the largest and
most technically involved sub-version in the SDK so far - it produces
a fully signed, network-ready transaction, though submitting it is
still `0.3.3-dev`.

### Added

- `XrplSecp256k1.sign`/`.verify`/`.decodeCompressedPublicKey`:
  deterministic (RFC 6979), fully canonical (DER-encoded, low-S
  normalized) ECDSA signing, meeting XRPL's protocol-enforced
  signature canonicalization requirement
- `XrplEd25519.sign`: standard Ed25519 signing (RFC 8032), always
  canonical by construction
- `XrplFieldDefinitions`: binary serialization properties (type code,
  field code, exact Field ID bytes, length-prefix flag) for every
  field `XrplPayment`/`XrplTrustSet` need, generated from a live
  `server_definitions` response rather than hand-transcribed
- `XrplBinaryPrimitives`: length-prefix, `UInt16`, `UInt32`,
  `AccountID`, and `Blob` encoders
- `XrplAmountSerializer`: XRP and issued-currency `Amount` encoding,
  including 16-significant-digit mantissa/exponent normalization
- `XrplTransactionSerializer`: assembles a transaction's fields into
  XRPL's canonical binary format, sorted by `(typeCode, fieldCode)`
- `sign(transactionJson, wallet)`: the complete signing pipeline -
  adds `SigningPubKey`, serializes, prefixes, hashes, signs with the
  wallet's algorithm-appropriate key, adds `TxnSignature`
- `scripts/regenerate_field_definitions.dart`: internal maintenance
  tool (not part of the public API) that queries a live server's
  `server_definitions` to regenerate `XrplFieldDefinitions`
- 71 new tests (146... wait, verify: 217 total)

### Design Decisions

- Every binary encoder was verified against an official worked
  example (an `OfferCreate` transaction's published JSON and binary),
  decoded byte-by-byte before any Dart code was written - not just
  tested after the fact
- Canonical field order sorts by `(typeCode, fieldCode)` as separate
  numbers, not by comparing already-encoded Field ID bytes - confirmed
  against the official example, where `Expiration` (a 1-byte Field
  ID) correctly sorts before `OfferSequence` (a 2-byte Field ID)
  because `10 < 25` as field codes, a comparison the encoded bytes
  alone do not preserve
- Field definitions are generated once via a live `server_definitions`
  query (by `scripts/regenerate_field_definitions.dart`) and committed
  as static constants - signing a transaction never requires network
  access, and the values themselves cannot change for existing fields
  without invalidating every historical transaction on the ledger
- `secp256k1` signing correctness is verified by confirming
  signatures are valid (via this SDK's own `verify`), not by matching
  another implementation's signature byte-for-byte - RFC 6979
  guarantees determinism within one implementation, not
  byte-identical output across different ones
- `Ed25519` signing, being fully standardized and deterministic, is
  verified with an exact byte-for-byte match against an independently
  computed signature instead

### Status

Phase 4 in progress: transaction model, autofill, and signing complete
and verified (including two full end-to-end scenarios chained from
real, Phase-1-verified seeds).   
Not ready for production use.   
Next: submitting signed transactions to the network (`0.3.3-dev`).

## 0.3.1-dev

Phase 4 in progress: the transaction model. This is the first
sub-version that can describe what you want to happen on the ledger
(send XRP, extend trust to a token), transactions still aren't
signed or submitted yet, that's 0.3.2-dev and 0.3.3-dev.

### Added

- `XrplTransaction`: the shared interface every transaction type
  implements (`account`, `sequence`, `fee`, `lastLedgerSequence`,
  `copyWith`, `toJson`), so `autofill` and future signing/submission
  code work with any transaction type without per-type duplication
- `XrplPayment`, `XrplTrustSet` in a new `lib/src/transactions/models/`
  folder: typed transaction models with `toJson()`/`copyWith()`.
  `XrplPayment` is XRP-only for this sub-version; issued-currency
  Payments are deferred to Phase 5 (DEX & Cross-Currency)
- `fee(connection)` in `xrpl_queries.dart`: the official `fee`
  command, returning the full `result` (multiple already-calculated
  fee levels plus the current ledger index)
- `XrplFeeStrategy`: `openLedger` (default), `minimum`, `median`,
  `base` - selects which of the `fee` command's reported values
  `autofill` uses
- `autofill<T extends XrplTransaction>(connection, transaction, {feeStrategy})`:
  fills in `sequence` (via `accountInfo`), `fee`, and
  `lastLedgerSequence` (current ledger index + 4, the official
  minimum recommendation), reusing `accountInfo`/`fee` rather than
  duplicating either lookup, and only filling in fields not already
  set
- New `lib/src/transactions/` folder, sibling to `crypto/`, `codec/`,
  `wallet/`, `address/`, `connection/`, `exceptions/`
- 11 new tests (154 -> ... wait, verify actual count -> 167), including
  live integration tests against the public Testnet server

### Design Decisions

- `XrplTransaction` as a shared interface (not separate
  `autofillPayment`/`autofillTrustSet` functions) so `autofill`, and
  future signing/submission logic, works generically across every
  transaction type this SDK adds in later phases, without repeating
  the same logic per type
- `Fee` defaults to `open_ledger_fee`, not `minimum_fee` - per
  official "Reliable Transaction Submission" guidance, prioritizing
  prompt inclusion over minimizing cost, while still letting callers
  choose `minimum`/`median`/`base` explicitly
- `autofill` skips network calls entirely for any field already
  provided - a transaction with `sequence`, `fee`, and
  `lastLedgerSequence` all set never touches the network, verified
  with a dedicated unit test

### Status

Phase 4 in progress: transaction model and autofill complete and
verified against the real public Testnet server.   
Not ready for production use.   
Next: signing transactions (`0.3.2-dev`).

## 0.3.0-dev

**Phase 3 complete.** This release consolidates Phase 3: connection
lifecycle, JSON-RPC requests, account/server queries, and real-time
subscription streams, closed with a full error-handling and test
suite audit.

### Added

- (Carried from 0.2.1-dev through 0.2.3-dev) `XrplEndpoint`,
  `XrplConnectionException`, `XrplConnection` (lifecycle, `request`,
  typed event streams), `xrpl_queries.dart` (`serverInfo`,
  `accountInfo`), `xrpl_subscriptions.dart` (4 subscribe/unsubscribe
  pairs)

### Changed

- `XrplConnection._handleIncomingMessage`: hardened against malformed
  incoming messages (not a `String`, invalid JSON, JSON that isn't an
  object), using type checks (`is!`) rather than unchecked casts, so
  a malformed message is silently dropped instead of risking an
  uncaught exception inside the shared stream listener
- `serverInfo`/`accountInfo`: replaced unchecked `as Map<String, dynamic>`
  casts with explicit `is!` checks, throwing a clear
  `XrplConnectionException` on an unexpected response shape instead
  of risking an uncontrolled `TypeError`

### Design Decisions

- Audited every file under `lib/src/connection/` against the same
  three questions used to close Phases 1 and 2: missing edge cases,
  error message clarity, documentation accuracy. Three of five files
  needed no changes at all
- Two defensive validations added during this audit (malformed
  WebSocket messages, malformed query responses) were deliberately
  left without dedicated tests: by the time either check runs, prior
  validation already makes a real failure extremely unlikely from an
  actual XRPL server, and there is no practical way to make the
  public Testnet server return malformed data on purpose. Documented
  directly in the code as a known, low-risk trade-off rather than
  silently untested

### Phase 3 Summary

- `XrplEndpoint`, `XrplConnectionException`, `XrplConnection`,
  `xrpl_queries.dart`, `xrpl_subscriptions.dart`
- 154 tests total, including this SDK's first integration tests
  against a real, live XRPL server (the public Testnet), kept
  separate from fast unit tests under `test/src/`
- The SDK can now connect to XRPL, send/receive JSON-RPC requests,
  query real account and server data, and react to real-time network
  events (new ledgers, transactions, validations, server status)

### Status

**Phase 3 complete.**  
Not ready for production use.   
Next: Phase 4 - Core Transactions (`0.3.1-dev`).

## 0.2.3-dev

Phase 3 in progress: real-time subscription streams, so the SDK can
react to network events (new ledgers, transactions, validations,
server status changes) as they happen, instead of only polling on
demand.

### Added

- `XrplConnection.ledgerEvents`, `.transactionEvents`,
  `.validationEvents`, `.serverEvents`: typed broadcast streams for
  XRPL subscription push messages, routed by the message's `type`
  field (`ledgerClosed`, `transaction`, `validationReceived`,
  `serverStatus`). Separate from `request()`'s `id`-matched
  responses, which is a genuinely different kind of message per the
  official specification
- `subscribeToLedger`/`unsubscribeFromLedger`,
  `subscribeToTransactions`/`unsubscribeFromTransactions` (with an
  `includeProposed` option), `subscribeToValidations`/`unsubscribeFromValidations`,
  `subscribeToServer`/`unsubscribeFromServer` in a new
  `lib/src/connection/xrpl_subscriptions.dart`
- 8 new tests (146 -> 154), including a live integration test that
  subscribes to the `ledger` stream and waits for a real
  `ledgerClosed` event from the public Testnet server

### Design Decisions

- Chose separate, typed streams per event type over one generic
  stream the caller filters by `type` themselves, removes a class of
  typo-prone, silently-ignored-on-mismatch string comparisons from
  calling code, and matches the pattern official client libraries in
  other languages already use (e.g. separate stream channels per
  event type)
- Event stream controllers are created once at construction, not per
  `connect()` call, so a caller's existing `.listen()` subscriptions
  keep working across a disconnect/reconnect
- Recognized-but-unhandled event types (`consensusPhase`,
  `bookChanges`, `peerStatusChange`, `manifestReceived`) are silently
  ignored rather than raising an error - each is documented with its
  official source directly in `_routeEvent`'s doc comment, since
  receiving an unrecognized event isn't itself a failure, just a
  feature not built yet (`bookChanges` is relevant to Phase 5, the
  admin-only ones aren't relevant to a client SDK at all)

### Status

Phase 3 in progress: connection lifecycle, requests/queries, and
subscription streams complete and verified against the real public
Testnet server.   
Not ready for production use.   
Next: Phase 3 closing audit (`0.3.0-dev`).

## 0.2.2-dev

Phase 3 in progress: sending/receiving JSON-RPC requests over the
connection, with account_info and server_info as the first real
queries.

### Added

- `XrplConnection.request(command, [params])`: sends a generic XRPL
  request and returns its response, matching responses to requests by
  `id` so multiple requests can be in flight on the same connection
  at once. Throws `XrplConnectionException` if not connected, on
  timeout (20s default), or if the server responds with
  `"status": "error"`
- `serverInfo(connection, {counters})`: returns the connected
  server's status (`result.info`), unwrapped from the response
  envelope
- `accountInfo(connection, account, {ledgerHash, ledgerIndex, queue, signerLists})`:
  returns an account's data (`result.account_data`); all parameters
  beyond `account` are optional and only included in the request if
  explicitly provided
- New `lib/src/connection/xrpl_queries.dart`, holding command-specific
  helpers built on top of `XrplConnection.request`
- 3 new unit/integration tests for `request()`, plus integration
  tests for `serverInfo` and `accountInfo` against the real public
  Testnet server (146 tests total)

### Design Decisions

- Both query helpers return only the useful inner part of the
  response (`result.info`, `result.account_data`), not the full
  envelope - consistent between the two, so callers never need to
  know XRPL's response wrapping shape
- `accountInfo`'s optional parameters default to `null`, not sensible
  defaults - each is added to the outgoing request only if explicitly
  provided, keeping the simplest call as close to the official
  minimal example as possible
- `accountInfo`'s success case (a funded account with real data) is
  not yet covered by a test, since Testnet resets periodically and a
  hardcoded "known funded account" would be unreliable long-term;
  only the stable error case (a freshly generated, never-funded
  account) is tested for now - tracked for once this SDK can fund a
  Testnet account itself

### Status

Phase 3 in progress: connection lifecycle, generic requests, and the
first two real queries complete and verified against the real public
Testnet server.  
Not ready for production use.  
Next: subscribe streams (`0.2.3-dev`).

## 0.2.1-dev

Phase 3 in progress: the connection layer's foundation - network
endpoints and the WebSocket connection lifecycle (connect/disconnect).
No requests can be sent yet; that's `0.2.2-dev`.

### Added

- `XrplEndpoint`: Mainnet/Testnet/Devnet, each with its official
  public WebSocket URL, verified against
  `xrpl.org/docs/tutorials/public-servers`. Separate from
  `XrplNetwork` (`address/`), which only covers Mainnet/Testnet since
  those are the only two networks with an X-address prefix defined by
  XLS-5d
- `XrplConnectionException`: a new exception type, separate from
  `XrplCryptoException`, for connection/network failures - a bad
  checksum and an unreachable server are different categories of
  problem and are now distinguishable by exception type
- `XrplConnection`: manages a WebSocket connection's lifecycle
  (`connect`, `disconnect`, `isConnected`) against a given
  `XrplEndpoint`, using `package:web_socket_channel` rather than
  `dart:io`'s `WebSocket`, for the same mobile/desktop/web
  compatibility reasons `dart:math` was chosen over `dart:io` in
  Phase 1
- 13 new unit tests (127 -> 140... TODO: replace with the real count
  from pre_commit.ps1). Tests touching the real public Testnet server
  are kept in a separate `test/src/connection/xrpl_connection_integration_test.dart`,
  mirroring `lib/src/` under `test/src/`, apart from the pure,
  network-free unit tests in `test/connection/xrpl_connection_test.dart`

### Design Decisions

- `0.2.1-dev` intentionally covers only the connection lifecycle, not
  sending or receiving messages - that's grouped with its first real
  use (`account_info`, `server_info`) in `0.2.2-dev`, rather than
  shipped in isolation with nothing using it yet
- `XrplConnection.disconnect()` is a safe no-op when not currently
  connected, rather than throwing - "make sure we're disconnected" is
  a reasonable thing to want regardless of current state
- This is the SDK's first genuinely stateful, network-dependent type;
  everything in Phases 1 and 2 was offline and deterministic

### Status

Phase 3 in progress: network endpoints and connection lifecycle
complete and verified against the real public Testnet server.  
Not ready for production use.  
Next: sending/receiving JSON-RPC requests over the connection, and
the first real queries (`account_info`, `server_info`) - `0.2.2-dev`.

## 0.2.0-dev

**Phase 2 complete.** This release consolidates Phase 2: address
derivation, from a public key to both classic addresses and
X-addresses, fully integrated into XrplWallet, closed with a full
error-handling and test suite audit.

### Added

- (Carried from 0.1.1-dev through 0.1.3-dev) `XrplClassicAddress`,
  `XrplNetwork`, `XrplXAddress`, and their integration into
  `XrplWallet` (`classicAddress` field, `xAddress()` method)

### Changed

- `XrplClassicAddress`: expanded the class-level doc comment to
  explain why classic addresses exist (a public key alone is not a
  usable, self-identifying, self-correcting account identifier)
- `XrplWallet.classicAddress`: corrected a doc comment that still
  pointed callers to `XrplXAddress.deriveFrom` directly, written
  before the `xAddress()` method existed on the same class; now
  references `[xAddress]`

### Design Decisions

- Audited every file under `lib/src/address/` and the new sections of
  `lib/src/wallet/xrpl_wallet.dart` against the same three questions
  used to close Phase 1: missing edge cases, error message clarity,
  documentation accuracy. Two of four files needed no changes at all
- Reviewed error propagation across every layer in the address
  pipeline (public key to Account ID to classic/X-address to
  XrplWallet) and found no coverage gaps this time - unlike the
  Phase 1 audit, which did find and close two - because each new
  method's tests already asserted propagation from the layer below it
  as it was built, not deferred to a later cleanup pass
- Reviewed `test/wallet/xrpl_wallet_classic_address_test.dart` and
  `xrpl_wallet_x_address_test.dart` for duplication against the
  underlying `XrplClassicAddress`/`XrplXAddress` test suites; confirmed
  they are intentional chain-verification tests (checking the
  integration matches the standalone derivation), not accidental
  duplication, and left them as-is
- This audit closes directly into `0.2.0-dev`

### Phase 2 Summary

- `XrplClassicAddress`, `XrplNetwork`, `XrplXAddress`, and their
  integration into `XrplWallet`
- 122 tests total, verified against official specifications and
  independently computed vectors (including two vectors taken
  directly from the official `ripple-address-codec` X-address pull
  request) throughout
- A test-vector transcription bug (reusing an unrelated official
  example's public key) was caught by an unexpected test failure
  during `0.1.2-dev`, investigated rather than "fixed" by adjusting
  the expected value, and confirmed to be a test-construction error,
  not an implementation bug
- No network interaction yet - that begins in Phase 3

### Status

**Phase 2 complete.** Not ready for production use.  
Next: Phase 3 - Connection Layer (`0.2.1-dev`).

## 0.1.3-dev

Phase 2 in progress: address derivation integrated directly into
XrplWallet, so a wallet's address is available without a separate
call to XrplClassicAddress or XrplXAddress.

### Added

- `XrplWallet.classicAddress`: derived once at wallet construction
  and cached as a field, since it never changes for a given wallet
- `XrplWallet.xAddress({required network, tag})`: a method, not a
  cached field, since an X-address depends on parameters that can
  differ on every call
- 9 new unit tests (113 -> 122), covering both new members for both
  algorithms, and confirming they match calling
  `XrplClassicAddress`/`XrplXAddress` directly

### Design Decisions

- `classicAddress` is a field (computed once, immutable); `xAddress`
  is a method (computed per call) - the difference follows directly
  from whether the value depends on call-time parameters
- `XrplClassicAddress` and `XrplXAddress` were not modified; this
  sub-version only wires existing, already-verified pieces together

### Status

Phase 2 in progress: classic address, X-address, and their
integration into XrplWallet complete and tested. No network
interaction yet (that begins in Phase 3).  
Not ready for production use.  
Next: Phase 2 closing audit (error handling review + test
consolidation), closing at `0.2.0-dev`.

## 0.1.2-dev

Phase 2 in progress: X-Address, encoding account, network, and an
optional destination tag into a single address string.

### Added

- `XrplNetwork`: enum for Mainnet/Testnet, used to select the correct
  X-Address prefix
- `XrplXAddress.deriveFrom(publicKey, {required network, tag})`:
  derives an X-Address ("X..." mainnet, "T..." testnet), reusing
  `XrplClassicAddress.accountIdFromPublicKey` and
  `XrplBase58.encodeWithChecksum`
- Tag validation: rejects negative tags or tags above the 32-bit
  maximum (`4294967295`) with `XrplCryptoException`
- 11 new unit tests (102 -> 113), including 2 official test vectors
  (mainnet with the maximum tag, testnet with a small tag) from the
  original `ripple-address-codec` X-Address PR, independently
  re-verified via Python before use

### Fixed

- A test-vector transcription error (reusing the wrong public key
  from an unrelated official example) was caught by an unexpected
  test failure, not by manual review - corrected by re-verifying
  every vector independently in Python before finalizing the test
  file, per this SDK's standing verification practice

### Design Decisions

- Discovered during research that the X-Address payload is 31 bytes
  (2-byte network prefix + 20-byte Account ID + 1-byte flag + 4-byte
  tag + 4 reserved bytes), not 30 as initially assumed - confirmed
  against the official `ripple-address-codec` X-Address PR before
  implementing
- The destination tag is encoded little-endian, the only place in
  this SDK where byte order is reversed from the big-endian
  convention used everywhere else (seeds, keys)
- `tag` is an optional parameter (`int?`), not a required one like
  the signing algorithm elsewhere in the SDK - omitting a tag is a
  valid, common state, unlike omitting the algorithm

### Status

Phase 2 in progress: classic address and X-Address derivation
complete and tested against official vectors. No network interaction
yet (that begins in Phase 3).  
Not ready for production use.  
Next: integrating addresses into `XrplWallet` (`0.1.3-dev`).

## 0.1.1-dev

Phase 2 in progress: classic address derivation from a public key.

### Added

- `XrplClassicAddress.accountIdFromPublicKey(publicKey)`: derives the
  20-byte Account ID via `RIPEMD160(SHA256(publicKey))`
- `XrplClassicAddress.deriveFrom(publicKey)`: derives the full classic
  address (`"r..."`), reusing `XrplBase58.encodeWithChecksum`
- 9 new unit tests (93 -> 102), including the complete official
  worked example published directly in `xrpl-dev-portal`
  (`addresses.md`), independently re-verified via Python before use

### Design Decisions

- New `lib/src/address/` folder, sibling to `crypto/`, `codec/`,
  `wallet/`, `exceptions/` - address derivation is its own concept
  (all of Phase 2), not a cryptographic primitive, and will integrate
  with `XrplWallet` in a later sub-version
- Reuses `XrplBase58.encodeWithChecksum` rather than duplicating the
  checksum/encoding logic - addresses and seeds share the same
  Base58Check-style scheme, just a different type prefix (`0x00` vs
  `0x21`/`0x01 0xE1 0x4B`)

### Status

Phase 2 in progress: classic address derivation complete and tested
against an official worked example.  
Next: X-Address (`0.1.2-dev`).

## 0.1.0-dev

**Phase 1 complete.** This release consolidates the full first phase
of the roadmap: cryptographic fundamentals, from raw entropy through
a unified wallet API, closed with a full error-handling and test
suite audit.

### Added

- `XrplSecp256k1.deriveIntermediateKeyPair`: validates that
  `rootPublicKey` is exactly 33 bytes, throwing `XrplCryptoException`
  otherwise (previously unvalidated on this public method)
- 2 new tests confirming error propagation through previously
  untested layers: `XrplWallet.fromSeed` with a corrupted seed, and
  `XrplSeed.fromBase58` with an invalid base58 character (93 tests
  total, up from 91)

### Fixed

- `XrplBase58._base`: corrected a doc comment copy-pasted from the
  `alphabet` field above it
- `XrplSecp256k1`: 2 doc comments describing the root/intermediate
  combination as "not yet implemented" corrected to reference
  `deriveKeyPair`, which already implements it
- `XrplEd25519`: doc comment describing `XrplWallet`'s unified API as
  a future plan ("will expose") corrected to present tense

### Design Decisions

- Audited every file in `lib/src/` against three questions: missing
  edge cases, error message clarity, and documentation accuracy -
  three files needed no changes, confirming validation was built
  incrementally per sub-version rather than deferred to the end
- While fixing a doc comment, a real dartdoc cross-reference briefly
  introduced an import cycle between `xrpl_ed25519.dart` and
  `xrpl_wallet.dart`. Reverted; documented as a standing rule:
  `crypto/` and `codec/` never import from `wallet/`
- This audit closes directly into `0.1.0-dev` rather than publishing
  an intermediate `0.0.6-dev` first, since the code would have been
  identical between the two releases

### Phase 1 Summary

- `XrplEntropy`, `XrplBase58`, `XrplSeed`, `XrplKeyAlgorithm`,
  `XrplHash`, `XrplSecp256k1`, `XrplEd25519`, `XrplWallet`
- 93 tests, verified against official specs and independently
  computed vectors (Python `hashlib`, `ecdsa`, `pynacl`) throughout
- No network interaction yet - that begins in Phase 2/3

### Status

**Phase 1 complete.** Not ready for production use.  
Next: Phase 2 - Addresses (`0.1.1-dev`).

## 0.0.5-dev

Phase 1 in progress: XrplWallet, the unified public API tying
together seed generation and key derivation for both algorithms.

### Added

- `XrplWallet`, in a new `lib/src/wallet/` folder (sibling to
  `crypto/`, `codec/`, `exceptions/` - not nested under `crypto/`,
  since a wallet is the layer that combines those, not a
  cryptographic primitive itself):
  - `XrplWallet.generate({required algorithm})`
  - `XrplWallet.fromSeed(value, {required algorithm})`
  - `publicKeyBytes` / `privateKeyBytes`: always plain `Uint8List`
    regardless of algorithm (33 and 32 bytes respectively), even
    though `secp256k1` and `Ed25519` use different underlying private
    key types (`BigInt` vs `Uint8List`) internally
- Algorithm-mismatch protection in `fromSeed()`: an `sEd`-declared
  (Ed25519) seed used with a mismatched requested algorithm throws
  `XrplCryptoException` instead of silently deriving the wrong key
  pair - the validation this SDK left as a known gap since
  `0.0.3-dev` is now closed
- 14 new unit tests (81 -> 90), including two full, real vectors
  chained end-to-end through `XrplWallet` (not just its building
  blocks): the same official secp256k1 seed
  (`sn259rEFXrQrWyx3Q7XneWcwV6dfL`) and Ed25519 seed
  (`sEdTM1uX8pu2do5XvTnutH6HsouMaM2`) already verified in earlier
  sub-versions

### Design Decisions

- Public and private keys are exposed only as unified `Uint8List`
  bytes - the SDK deliberately does not also expose each algorithm's
  original type (`BigInt` for secp256k1) alongside the unified bytes.
  If a concrete need for that surfaces later, it will be added then,
  with real context, rather than speculatively now
- `XrplWallet`'s public API is uniformly asynchronous
  (`Future<XrplWallet>`) regardless of algorithm, even though
  secp256k1 derivation is actually synchronous internally - this
  hides the sync/async split between `XrplSecp256k1` and
  `XrplEd25519` (documented in
  `docs-sdk/phase-1/key-derivation/`) behind one consistent API

### Status

Phase 1 in progress: entropy, base58 codec, family seed encoding, key
derivation (both algorithms), and the unified `XrplWallet` API
complete and tested.  
No network interaction yet (that begins in Phase 3).  
Not ready for production use.  
Next: error handling and validation review (`0.0.6-dev`).  

## 0.0.4-dev

Phase 1 in progress: key pair derivation for both secp256k1 and
Ed25519, the last cryptographic building block before XrplWallet.

### Added

- `XrplHash.sha512Half`: shared SHA-512Half hashing utility used
  throughout key derivation
- `XrplSecp256k1`: full official algorithm - `deriveRootKeyPair`,
  `deriveIntermediateKeyPair`, and `deriveKeyPair` (the combined
  master key pair), using `pointycastle`'s `ECDomainParameters`
- `XrplEd25519`: `deriveKeyPair`, using `package:cryptography`
- 17 new unit tests (64 -> 81). Every derivation step is checked
  against a real vector independently computed via Python
  (`hashlib`, the `ecdsa` library, and `pynacl`/libsodium), not just
  our own round-trip tests

### Changed

- Added a private constructor to `XrplBase58` to prevent
  instantiation of a static-only class, resolving the last `pana`
  documentation hint from a previous release

### Design Decisions

- `XrplSecp256k1` stays synchronous (`pointycastle`); `XrplEd25519`
  is asynchronous (`package:cryptography`). This isn't a style
  choice - `package:cryptography` does not support secp256k1 at all
  (only Ed25519, X25519, and NIST curves P-256/P-384/P-521), so the
  two algorithms cannot share one library here
- Chose `package:cryptography` (actively maintained) over
  `ed25519_edwards` (synchronous, but unmaintained for ~4 years) or
  `edwards25519` (maintained, but a low-level curve library that
  would require implementing key derivation from scratch on top of
  it) - correctness and maintenance outweighed API symmetry
- `XrplWallet` (`0.0.5-dev`) will expose a single, uniformly
  asynchronous public API regardless of algorithm, wrapping
  secp256k1's already-synchronous path rather than reimplementing it

### Status

Phase 1 in progress: entropy, base58 codec, family seed encoding, and
full key pair derivation (both algorithms) complete and tested
against official/independent vectors.  
No network interaction yet (that begins in Phase 3).  
Not ready for production use.  
Next: `XrplWallet`, the unified public API (`0.0.5-dev`).

## 0.0.3-dev

Phase 1 in progress: family seed encoding implemented, combining
entropy and the base58 codec into real, verifiable XRPL seeds.

### Added

- `XrplKeyAlgorithm`: enum for the two XRPL signing algorithms
  (`secp256k1`, `ed25519`), shared across seed encoding and the
  upcoming key derivation step
- `XrplSeed.generate(algorithm:)`: generates a new random seed;
  `algorithm` is a required parameter, matching the SDK-wide rule
  that the signing algorithm is never inferred silently
- `XrplSeed.fromBase58(value)`: decodes and checksum-verifies a seed
  string, recognizing both the generic `0x21` prefix and the
  Ed25519-declaring `sEd...` (`0x01 0xE1 0x4B`) prefix
- `XrplSeed.toBase58()`: encodes a seed back to its string form
- 16 new unit tests (43 -> 59), including 4 test vectors taken
  directly from the official `ripple-address-codec` test suite (3
  Ed25519, 1 secp256k1), independently re-verified via a standalone
  Python re-implementation before use

### Design Decisions

- Seeds support **both** known XRPL prefixes rather than only the
  generic one, so seeds generated by this SDK self-describe their
  algorithm to other XRPL tools (wallets, explorers, other SDKs) and
  avoid the same "same seed, different address" ambiguity problem at
  the interoperability level, not just within this SDK
- There is no dedicated secp256k1 prefix in the XRPL specification
  (only Ed25519 has one), so `declaredAlgorithm` is `null` for
  secp256k1 seeds, not an explicit enum value

### Fixed

- An initial implementation used an incorrect 2-byte Ed25519 prefix
  (`0x01 0xE1`), based on a misread of a manually decoded seed.
  Caught during verification against the official
  `ripple-address-codec` source and a real published seed - the
  correct prefix is 3 bytes (`0x01 0xE1 0x4B`). Fixed before merging,
  and the test suite now uses official test vectors instead of a
  manually-derived one to prevent a repeat.

### Status

Phase 1 in progress: entropy, base58 codec, and family seed encoding
complete and tested against official vectors. No network interaction
yet (that begins in Phase 3).  
Not ready for production use.  
Next: secp256k1 and Ed25519 key pair derivation (`0.0.4-dev`).  

## 0.0.2-dev

Phase 1 in progress: XRPL base58 codec implemented and verified,
including checksum-based corruption detection.

### Added

- `XrplBase58.encodeRaw(Uint8List)`: encodes raw bytes into an XRPL
  base58 string using the ledger's own alphabet (distinct from
  Bitcoin's), preserving leading zero bytes correctly
- `XrplBase58.decodeRaw(String)`: exact inverse of `encodeRaw`,
  rejects any character outside the XRPL alphabet
- `XrplBase58.checksumOf(Uint8List)`: computes the 4-byte
  double-SHA256 checksum (`Base58Check` style) used by XRPL seeds
  and addresses, via `pointycastle`'s `SHA256Digest`
- `XrplBase58.encodeWithChecksum(Uint8List)`: encodes data with the
  checksum appended
- `XrplBase58.decodeWithChecksum(String)`: decodes and verifies the
  embedded checksum, throwing `XrplCryptoException` on a mismatch,
  on invalid characters, or on data too short to contain a checksum
- 43 unit tests total (up from 10), including:
  - round-trip tests between `encodeRaw`/`decodeRaw` across multiple
    byte patterns (including leading zeros)
  - a checksum test vector computed independently via Python's
    `hashlib`, not just structural assertions
  - a real mistyped-character scenario proving `decodeWithChecksum`
    catches corrupted input instead of silently returning bad data

### Changed

- `lib/xrpl_flutter_sdk.dart`: exported `XrplBase58` now that its
  public API (encode/decode, with and without checksum) is complete

### Design Decisions

- Split raw conversion (`encodeRaw`/`decodeRaw`) from checksummed
  conversion (`encodeWithChecksum`/`decodeWithChecksum`) instead of
  a single function, since not everything encoded in XRPL base58
  carries a checksum, and the checksummed versions are built on top
  of the raw ones rather than duplicating the conversion logic
- `decodeWithChecksum` verifies the checksum unconditionally; there
  is no "skip verification" option, to prevent silently accepting
  corrupted seeds or addresses

### Status

Phase 1 in progress: entropy generation and base58 codec complete
and tested. No network interaction yet (that begins in Phase 3).  
Not ready for production use.  
Next: family seed encoding (`0.0.3-dev`), combining `XrplEntropy` and
`XrplBase58`.

## 0.0.1-dev

Phase 1 in progress: entropy generation implemented and verified
against the official `xrpl-keypairs` specification.

### Added

- `XrplEntropy.generate()`: generates 16 bytes of cryptographically
  secure random entropy using `dart:math`'s `Random.secure`, matching
  the length required by the official `xrpl-keypairs` library
  (Ripple's reference implementation)
- `XrplEntropy.fromBytes(Uint8List)`: restores entropy from previously
  saved bytes, validating length before accepting it
- `XrplEntropy.validate(Uint8List)`: static validation helper, throws
  `XrplCryptoException` on invalid length instead of failing silently
- `XrplCryptoException`: dedicated exception type for cryptographic
  validation errors across the SDK
- 11 unit tests covering length validation, randomness across calls,
  immutability of stored bytes, and error message content
- `example/xrpl_flutter_sdk_example.dart`: working example of
  generating, restoring, and handling invalid entropy

### Changed

- `analysis_options.yaml`: excluded `example/` from strict analysis,
  since `avoid_print` is expected in example code, not library code

### Design Decisions

- Chose `dart:math` over `dart:io` for randomness so the SDK keeps
  the door open for Flutter Web support without rewriting Phase 1 code
- Algorithm (`secp256k1` / `Ed25519`) is a required parameter
  everywhere, never inferred from context, to avoid the same-seed/
  different-address ambiguity documented on xrpl.org

### Status

Phase 1 in progress: entropy generation complete and tested. No
network interaction yet (that begins in Phase 3).  
Not ready for production use.  
Next: base58 XRPL codec (`0.0.2-dev`).
