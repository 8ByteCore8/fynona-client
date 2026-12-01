import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/investments.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show amountWire;
import '../operations/operation_labels.dart' show wireDay;
import '../profiles/profile_dialogs.dart' show EditorDialog;
import 'investment_labels.dart';

const investmentTypeKey = ValueKey('investment-type');
const investmentInstrumentKey = ValueKey('investment-instrument');
const investmentQuantityKey = ValueKey('investment-quantity');
const investmentCurrencyKey = ValueKey('investment-currency');
const investmentAmountKey = ValueKey('investment-amount');
const investmentFeeKey = ValueKey('investment-fee');
const investmentDateKey = ValueKey('investment-date');
const instrumentCreateKey = ValueKey('instrument-create');
const instrumentClassKey = ValueKey('instrument-class');
const instrumentNameKey = ValueKey('instrument-name');
const instrumentScaleKey = ValueKey('instrument-scale');
const instrumentIdentifierKey = ValueKey('instrument-identifier');
const instrumentIsinKey = ValueKey('instrument-isin');
const instrumentTickerKey = ValueKey('instrument-ticker');
const instrumentExchangeKey = ValueKey('instrument-exchange');
const instrumentNetworkKey = ValueKey('instrument-network');
const instrumentContractKey = ValueKey('instrument-contract');
const priceAmountKey = ValueKey('price-amount');
const priceCurrencyKey = ValueKey('price-currency');
const priceDateKey = ValueKey('price-date');

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _positiveDecimal = RegExp(r'^[0-9]+(\.[0-9]+)?$');
final _signedDecimal = RegExp(r'^-?[0-9]+(\.[0-9]+)?$');

String? _dayError(AppLocalizations l, String? value) {
  final text = value?.trim() ?? '';
  return _day.hasMatch(text) && DateTime.tryParse(text) != null
      ? null
      : l.regimeDateInvalid;
}

String? _positive(AppLocalizations l, String? value) =>
    _positiveDecimal.hasMatch(amountWire(value ?? ''))
    ? null
    : l.operationAmountInvalid;

/// An optional positive amount: empty passes.
String? _optionalPositive(AppLocalizations l, String? value) =>
    amountWire(value ?? '').isEmpty ? null : _positive(l, value);

/// Noon UTC of a typed day, so the day is the same in every time zone.
DateTime _noon(String text) {
  final day = DateTime.parse(text.trim());
  return DateTime.utc(day.year, day.month, day.day, 12);
}

/// The field errors of a refused request (`422`, or [also] such as `409
/// instrument.duplicate`) that all name one of [fields] by their first path
/// segment; null for any other failure, which shows under the form.
Map<String, String>? _byField(
  ApiProblemException e,
  Set<String> fields, {
  Set<String> also = const {},
}) {
  final errors = e.problem.errors ?? const <ProblemFieldError>[];
  if ((e.code != 'request.unprocessable' && !also.contains(e.code)) ||
      errors.isEmpty) {
    return null;
  }
  final refused = <String, String>{};
  for (final error in errors) {
    final field = error.field.split('/').where((s) => s.isNotEmpty).firstOrNull;
    if (field == null || !fields.contains(field)) return null;
    refused[field] = [?refused[field], error.detail].join('\n');
  }
  return refused;
}

/// The idempotency key of a dialog: the one already sent while the body
/// stays the same, so a repeat is a replay (API-20).
mixin _IdempotentBody {
  String? _sentBody;
  String _key = newIdempotencyKey();

  String keyFor(Map<String, Object?> body) {
    final encoded = jsonEncode(body);
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    return _key;
  }
}

/// A manual investment operation on the manual custody [account] (DOM-72):
/// buy, sell (each with its commission), dividend (with the tax withheld)
/// or split, of an instrument picked from the list or created on the spot.
/// An instrument missing from the account's commodity set is added to it
/// first. The server's refusal of a field shows under that field. Returns
/// the booked operation.
Future<InvestmentOperation?> showInvestmentOperationDialog(
  BuildContext context, {
  required Account account,
}) => showDialog<InvestmentOperation>(
  context: context,
  builder: (_) => _OperationDialog(account: account),
);

class _OperationDialog extends ConsumerStatefulWidget {
  const _OperationDialog({required this.account});

  final Account account;

  @override
  ConsumerState<_OperationDialog> createState() => _OperationDialogState();
}

class _OperationDialogState extends ConsumerState<_OperationDialog>
    with AuthFormState, _IdempotentBody {
  InvestmentOperationType _type = InvestmentOperationType.buy;
  String? _instrument;
  late final List<String> _currencies = [
    for (final c in widget.account.commodities)
      if (manualCurrencies.contains(c)) c,
  ];
  late String _currency = _currencies.isEmpty
      ? widget.account.currency
      : _currencies.first;
  final _quantity = TextEditingController();
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _date = TextEditingController(text: wireDay(DateTime.now()));

  /// Instruments created in this dialog, until the list is read again.
  final _created = <Instrument>[];
  Map<String, String> _refused = const {};

  bool get _trade =>
      _type == InvestmentOperationType.buy ||
      _type == InvestmentOperationType.sell;
  bool get _split => _type == InvestmentOperationType.split;

  @override
  void dispose() {
    _quantity.dispose();
    _amount.dispose();
    _fee.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _newInstrument() async {
    final created = await showInstrumentDialog(context);
    if (created == null || !mounted) return;
    ref.invalidate(instrumentsProvider);
    setState(() {
      _created.add(created);
      _instrument = created.id;
    });
  }

  /// Adds [instrument] to the account's commodity set when it is not there
  /// yet (DOM-4), against the account's current version.
  Future<void> _ensureHeld(Instrument instrument) async {
    final transport = ref.read(apiTransportProvider);
    final current = await transport.getMoneyAccount(widget.account.id);
    final set = current.value.commodities;
    if (set.contains(instrument.commodity)) return;
    await transport.updateMoneyAccount(
      widget.account.id,
      AccountUpdate(commodities: [...set, instrument.commodity]),
      etag: current.etag,
    );
  }

  Future<void> _save(List<Instrument> instruments) => submit(() async {
    setState(() => _refused = const {});
    final instrument = instruments.firstWhere((i) => i.id == _instrument);
    final fee = amountWire(_fee.text);
    final body = InvestmentOperationCreate(
      accountId: widget.account.id,
      instrumentId: instrument.id,
      type: _type,
      occurredAt: _noon(_date.text),
      quantity: _type == InvestmentOperationType.dividend
          ? null
          : WireDecimal.parse(amountWire(_quantity.text)),
      amount: _split
          ? null
          : Money(
              amount: WireDecimal.parse(amountWire(_amount.text)),
              currency: _currency,
            ),
      fee: _split || fee.isEmpty ? null : WireDecimal.parse(fee),
    );
    final key = keyFor(body.toJson());
    try {
      await _ensureHeld(instrument);
      final booked = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.investments.createInvestmentOperation(
              idempotencyKey: key,
              body: body,
            ),
          );
      if (mounted) Navigator.pop(context, booked);
    } on ApiProblemException catch (e) {
      final refused = _byField(e, const {
        'quantity',
        'amount',
        'fee',
        'occurred_at',
        'instrument_id',
      });
      if (refused == null) rethrow;
      if (mounted) setState(() => _refused = refused);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final listed = ref.watch(instrumentsProvider).value ?? const [];
    final instruments = [
      ...listed,
      for (final c in _created)
        if (!listed.any((i) => i.id == c.id)) c,
    ];
    return EditorDialog(
      title: l.investmentsAddOperation,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: () => _save(instruments),
      children: [
        DropdownButtonFormField<InvestmentOperationType>(
          key: investmentTypeKey,
          initialValue: _type,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.investmentType),
          items: [
            for (final v in InvestmentOperationTypeValue.values)
              DropdownMenuItem(
                value: InvestmentOperationTypeKnown(v),
                child: Text(
                  investmentTypeLabel(l, InvestmentOperationTypeKnown(v)),
                ),
              ),
          ],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: investmentInstrumentKey,
                initialValue: _instrument,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l.investmentInstrument,
                  errorText: _refused['instrument_id'],
                  errorMaxLines: 3,
                ),
                items: [
                  for (final i in instruments)
                    DropdownMenuItem(
                      value: i.id,
                      child: Text(
                        holdingName(i, i.commodity),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _instrument = v),
                validator: (v) =>
                    v == null ? l.investmentInstrumentRequired : null,
              ),
            ),
            IconButton(
              key: instrumentCreateKey,
              tooltip: l.instrumentCreate,
              onPressed: busy ? null : _newInstrument,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (_type != InvestmentOperationType.dividend)
          TextFormField(
            key: investmentQuantityKey,
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              labelText: _split
                  ? l.investmentSplitQuantity
                  : l.investmentQuantity,
              errorText: _refused['quantity'],
              errorMaxLines: 3,
            ),
            validator: (v) => !_split
                ? _positive(l, v)
                : _signedDecimal.hasMatch(amountWire(v ?? ''))
                ? null
                : l.investmentSplitInvalid,
          ),
        if (!_split) ...[
          DropdownButtonFormField<String>(
            key: investmentCurrencyKey,
            initialValue: _currency,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.moneyAccountCurrency),
            items: [
              for (final c in _currencies.isEmpty ? [_currency] : _currencies)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() => _currency = v ?? _currency),
          ),
          TextFormField(
            key: investmentAmountKey,
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.investmentAmount,
              suffixText: _currency,
              errorText: _refused['amount'],
              errorMaxLines: 3,
            ),
            validator: (v) => _positive(l, v),
          ),
          TextFormField(
            key: investmentFeeKey,
            controller: _fee,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _trade ? l.investmentCommission : l.investmentWithheld,
              suffixText: _currency,
              errorText: _refused['fee'],
              errorMaxLines: 3,
            ),
            validator: (v) => _optionalPositive(l, v),
          ),
        ],
        TextFormField(
          key: investmentDateKey,
          controller: _date,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: l.operationDate,
            errorText: _refused['occurred_at'],
            errorMaxLines: 3,
          ),
          validator: (v) => _dayError(l, v),
        ),
        const SizedBox(height: FynonaTokens.space4),
      ],
    );
  }
}

/// The decimals a new instrument starts with: whole units, as a share.
const _defaultScale = 0;

/// How a new instrument is identified (DOM-70).
enum _IdKind { isin, ticker, token }

/// A new instrument of the user (DOM-70): class, name, the decimals of a
/// quantity and one identifier (an ISIN, a ticker with its exchange, or a
/// token on a network with its contract). A duplicate or refused identifier
/// shows under its field. Returns the instrument.
Future<Instrument?> showInstrumentDialog(BuildContext context) =>
    showDialog<Instrument>(
      context: context,
      builder: (_) => const _InstrumentDialog(),
    );

class _InstrumentDialog extends ConsumerStatefulWidget {
  const _InstrumentDialog();

  @override
  ConsumerState<_InstrumentDialog> createState() => _InstrumentDialogState();
}

class _InstrumentDialogState extends ConsumerState<_InstrumentDialog>
    with AuthFormState, _IdempotentBody {
  InstrumentClass _class = InstrumentClass.stock;
  _IdKind _kind = _IdKind.isin;
  final _name = TextEditingController();
  final _scale = TextEditingController(text: _defaultScale.toString());
  final _isin = TextEditingController();
  final _ticker = TextEditingController();
  final _exchange = TextEditingController();
  final _network = TextEditingController();
  final _contract = TextEditingController();
  Map<String, String> _refused = const {};

  @override
  void dispose() {
    for (final c in [
      _name,
      _scale,
      _isin,
      _ticker,
      _exchange,
      _network,
      _contract,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _text(TextEditingController c) {
    final text = c.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() => submit(() async {
    setState(() => _refused = const {});
    final body = InstrumentCreate(
      class2: _class,
      name: _name.text.trim(),
      scale: int.parse(_scale.text.trim()),
      isin: _kind == _IdKind.isin ? _text(_isin) : null,
      ticker: _kind == _IdKind.ticker ? _text(_ticker) : null,
      exchange: _kind == _IdKind.ticker ? _text(_exchange) : null,
      network: _kind == _IdKind.token ? _text(_network) : null,
      contract: _kind == _IdKind.token ? _text(_contract) : null,
    );
    final key = keyFor(body.toJson());
    try {
      final created = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.investments.createInstrument(
              idempotencyKey: key,
              body: body,
            ),
          );
      if (mounted) Navigator.pop(context, created);
    } on ApiProblemException catch (e) {
      final refused = _byField(
        e,
        const {
          'class',
          'name',
          'scale',
          'isin',
          'ticker',
          'exchange',
          'network',
          'contract',
        },
        also: const {'instrument.duplicate'},
      );
      if (refused == null) rethrow;
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      setState(
        () => _refused = e.code == 'instrument.duplicate'
            ? {for (final f in refused.keys) f: l.instrumentDuplicate}
            : refused,
      );
    }
  });

  Widget _field(
    Key key,
    TextEditingController controller,
    String label,
    String field, {
    bool required = false,
  }) {
    final l = AppLocalizations.of(context);
    return TextFormField(
      key: key,
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        errorText: _refused[field],
        errorMaxLines: 3,
      ),
      validator: (v) => required && (v?.trim() ?? '').isEmpty
          ? l.instrumentFieldRequired
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.instrumentCreate,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: _save,
      children: [
        DropdownButtonFormField<InstrumentClass>(
          key: instrumentClassKey,
          initialValue: _class,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.instrumentClass),
          items: [
            for (final v in InstrumentClassValue.values)
              DropdownMenuItem(
                value: InstrumentClassKnown(v),
                child: Text(instrumentClassLabel(l, InstrumentClassKnown(v))),
              ),
          ],
          onChanged: (v) => setState(() => _class = v ?? _class),
        ),
        _field(
          instrumentNameKey,
          _name,
          l.instrumentName,
          'name',
          required: true,
        ),
        TextFormField(
          key: instrumentScaleKey,
          controller: _scale,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l.instrumentScale,
            errorText: _refused['scale'],
            errorMaxLines: 3,
          ),
          validator: (v) {
            final scale = int.tryParse(v?.trim() ?? '');
            return scale == null || scale < 0 || scale > 18
                ? l.instrumentScaleInvalid
                : null;
          },
        ),
        DropdownButtonFormField<_IdKind>(
          key: instrumentIdentifierKey,
          initialValue: _kind,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.instrumentIdentifier),
          items: [
            DropdownMenuItem(
              value: _IdKind.isin,
              child: Text(l.instrumentByIsin),
            ),
            DropdownMenuItem(
              value: _IdKind.ticker,
              child: Text(l.instrumentByTicker),
            ),
            DropdownMenuItem(
              value: _IdKind.token,
              child: Text(l.instrumentByToken),
            ),
          ],
          onChanged: (v) => setState(() => _kind = v ?? _kind),
        ),
        ...switch (_kind) {
          _IdKind.isin => [
            _field(
              instrumentIsinKey,
              _isin,
              l.instrumentByIsin,
              'isin',
              required: true,
            ),
          ],
          _IdKind.ticker => [
            _field(
              instrumentTickerKey,
              _ticker,
              l.instrumentTicker,
              'ticker',
              required: true,
            ),
            _field(
              instrumentExchangeKey,
              _exchange,
              l.instrumentExchange,
              'exchange',
            ),
          ],
          _IdKind.token => [
            _field(
              instrumentNetworkKey,
              _network,
              l.instrumentNetwork,
              'network',
              required: true,
            ),
            _field(
              instrumentContractKey,
              _contract,
              l.instrumentContract,
              'contract',
            ),
          ],
        },
        const SizedBox(height: FynonaTokens.space4),
      ],
    );
  }
}

/// A manual price of one unit of [instrument] for a day (DOM-73): the
/// amount, its currency and the day. Returns the stored price.
Future<PriceSnapshot?> showPriceDialog(
  BuildContext context, {
  required Instrument instrument,
}) => showDialog<PriceSnapshot>(
  context: context,
  builder: (_) => _PriceDialog(instrument: instrument),
);

class _PriceDialog extends ConsumerStatefulWidget {
  const _PriceDialog({required this.instrument});

  final Instrument instrument;

  @override
  ConsumerState<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends ConsumerState<_PriceDialog>
    with AuthFormState, _IdempotentBody {
  String _currency = manualCurrencies.first;
  final _price = TextEditingController();
  final _date = TextEditingController(text: wireDay(DateTime.now()));
  Map<String, String> _refused = const {};

  @override
  void dispose() {
    _price.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _save() => submit(() async {
    setState(() => _refused = const {});
    final body = PriceCreate(
      instrumentId: widget.instrument.id,
      price: Money(
        amount: WireDecimal.parse(amountWire(_price.text)),
        currency: _currency,
      ),
      asOf: _date.text.trim(),
    );
    final key = keyFor(body.toJson());
    try {
      final stored = await ref
          .read(apiTransportProvider)
          .call(
            (api) =>
                api.investments.createPrice(idempotencyKey: key, body: body),
          );
      if (mounted) Navigator.pop(context, stored);
    } on ApiProblemException catch (e) {
      final refused = _byField(e, const {'price', 'as_of'});
      if (refused == null) rethrow;
      if (mounted) setState(() => _refused = refused);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.priceCreateTitle,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: _save,
      children: [
        Text(holdingName(widget.instrument, widget.instrument.commodity)),
        DropdownButtonFormField<String>(
          key: priceCurrencyKey,
          initialValue: _currency,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.moneyAccountCurrency),
          items: [
            for (final c in manualCurrencies)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() => _currency = v ?? _currency),
        ),
        TextFormField(
          key: priceAmountKey,
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l.priceAmount,
            suffixText: _currency,
            errorText: _refused['price'],
            errorMaxLines: 3,
          ),
          validator: (v) => _positive(l, v),
        ),
        TextFormField(
          key: priceDateKey,
          controller: _date,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: l.operationDate,
            errorText: _refused['as_of'],
            errorMaxLines: 3,
          ),
          validator: (v) => _dayError(l, v),
        ),
        const SizedBox(height: FynonaTokens.space4),
      ],
    );
  }
}
