import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show amountWire;
import '../operations/operation_labels.dart' show wireDay;
import 'profile_labels.dart';

const editorSubmitKey = ValueKey('editor-submit');
const profileTemplateFieldKey = ValueKey('profile-template');
const profileNameFieldKey = ValueKey('profile-name');
const regimeFieldKey = ValueKey('regime-code');
const regimeVatKey = ValueKey('regime-vat');
const regimeFromKey = ValueKey('regime-from');
const regimePickDateKey = ValueKey('regime-pick-date');
const accountKindFieldKey = ValueKey('money-account-kind');
const accountCurrencyFieldKey = ValueKey('money-account-currency');
const accountNameFieldKey = ValueKey('money-account-name');
const accountOpeningFieldKey = ValueKey('money-account-opening');
const exchangeFromCurrencyKey = ValueKey('exchange-from-currency');
const exchangeFromAmountKey = ValueKey('exchange-from-amount');
const exchangeToCurrencyKey = ValueKey('exchange-to-currency');
const exchangeToAmountKey = ValueKey('exchange-to-amount');
const exchangeDateKey = ValueKey('exchange-date');

/// The chip of [code] in an account's currency set.
ValueKey<String> accountCommodityKey(String code) =>
    ValueKey('money-account-commodity-$code');

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _currency = RegExp(r'^[A-Z0-9]{2,16}$');
final _decimal = RegExp(r'^-?[0-9]+(\.[0-9]+)?$');
final _positiveDecimal = RegExp(r'^[0-9]+(\.[0-9]+)?$');

String? _required(AppLocalizations l, String? value) =>
    (value?.trim() ?? '').isEmpty ? l.commonNameRequired : null;

/// A dialog form: [children] above the failure text, cancel and [action].
class EditorDialog extends StatelessWidget {
  const EditorDialog({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.error,
    required this.busy,
    required this.action,
    required this.onSubmit,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final Object? error;
  final bool busy;
  final String action;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    return AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...children,
              if (error != null)
                AuthMessage(problemText(l, error), error: true),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          key: editorSubmitKey,
          onPressed: busy ? null : onSubmit,
          child: Text(action),
        ),
      ],
    );
  }
}

/// Creates a profile from a template (DOM-1, DOM-2) and returns it; a
/// `402 entitlement.exceeded` stays in the dialog while the app shows the
/// plan offer (MON-4).
Future<FinanceProfile?> showCreateProfileDialog(BuildContext context) =>
    showDialog<FinanceProfile>(
      context: context,
      builder: (_) => const _CreateProfile(),
    );

class _CreateProfile extends ConsumerStatefulWidget {
  const _CreateProfile();

  @override
  ConsumerState<_CreateProfile> createState() => _CreateProfileState();
}

class _CreateProfileState extends ConsumerState<_CreateProfile>
    with AuthFormState {
  final _name = TextEditingController();
  ProfileTemplate _template = ProfileTemplate.personal;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() => submit(() async {
    final key = newIdempotencyKey();
    final profile = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.profiles.createProfile(
            idempotencyKey: key,
            body: FinanceProfileCreate(
              template: _template,
              name: _name.text.trim(),
            ),
          ),
        );
    if (mounted) Navigator.pop(context, profile);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.profileCreate,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonCreate,
      onSubmit: _create,
      children: [
        DropdownButtonFormField<ProfileTemplate>(
          key: profileTemplateFieldKey,
          initialValue: _template,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.profileTemplate),
          items: [
            for (final t in const [
              ProfileTemplate.personal,
              ProfileTemplate.fop,
              ProfileTemplate.tov,
              ProfileTemplate.investment,
            ])
              DropdownMenuItem(value: t, child: Text(templateLabel(l, t))),
          ],
          onChanged: (v) => setState(() => _template = v ?? _template),
        ),
        TextFormField(
          key: profileNameFieldKey,
          controller: _name,
          maxLength: 100,
          decoration: InputDecoration(labelText: l.commonName),
          validator: (v) => _required(l, v),
        ),
      ],
    );
  }
}

/// Changes the regime of a `fop` or `tov` profile from a date (DOM-3) and
/// returns the whole history; the server's refusal (a start that rewrites
/// the past, a regime of another template) stays in the dialog as its text.
Future<List<Regime>?> showRegimeDialog(
  BuildContext context, {
  required FinanceProfile profile,
}) => showDialog<List<Regime>>(
  context: context,
  builder: (_) => _RegimeDialog(profile: profile),
);

class _RegimeDialog extends ConsumerStatefulWidget {
  const _RegimeDialog({required this.profile});

  final FinanceProfile profile;

  @override
  ConsumerState<_RegimeDialog> createState() => _RegimeDialogState();
}

class _RegimeDialogState extends ConsumerState<_RegimeDialog>
    with AuthFormState {
  final _from = TextEditingController();
  late final _choices = regimesOf(widget.profile.template);
  late RegimeCode? _regime = _choices.firstOrNull;
  bool _vat = false;

  @override
  void dispose() {
    _from.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_from.text) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _from.text = '${picked.year}-${two(picked.month)}-${two(picked.day)}';
  }

  Future<void> _save() => submit(() async {
    final regime = _regime;
    if (regime == null) return;
    final key = newIdempotencyKey();
    final list = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.profiles.addRegime(
            id: widget.profile.id,
            idempotencyKey: key,
            body: RegimeCreate(
              regime: regime,
              vatPayer: _vat,
              effectiveFrom: _from.text.trim(),
            ),
          ),
        );
    if (mounted) Navigator.pop(context, list.items);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.regimeChange,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: _save,
      children: [
        DropdownButtonFormField<RegimeCode>(
          key: regimeFieldKey,
          initialValue: _regime,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.regimeField),
          items: [
            for (final r in _choices)
              DropdownMenuItem(value: r, child: Text(regimeLabel(l, r))),
          ],
          onChanged: (v) => setState(() => _regime = v ?? _regime),
        ),
        SwitchListTile(
          key: regimeVatKey,
          contentPadding: EdgeInsetsDirectional.zero,
          title: Text(l.regimeVatPayer),
          value: _vat,
          onChanged: (v) => setState(() => _vat = v),
        ),
        TextFormField(
          key: regimeFromKey,
          controller: _from,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: l.regimeFrom,
            suffixIcon: IconButton(
              key: regimePickDateKey,
              tooltip: l.regimePickDate,
              icon: const Icon(Icons.calendar_month_rounded),
              onPressed: _pickDate,
            ),
          ),
          validator: (v) {
            final text = v?.trim() ?? '';
            return _day.hasMatch(text) && DateTime.tryParse(text) != null
                ? null
                : l.regimeDateInvalid;
          },
        ),
      ],
    );
  }
}

/// Creates a manual account in [profile] (DOM-20, DOM-22) and returns it.
/// The opening balance goes to the server as the typed decimal string (a
/// comma read as the decimal point); the client never computes with it.
Future<Account?> showCreateAccountDialog(
  BuildContext context, {
  required FinanceProfile profile,
}) => showDialog<Account>(
  context: context,
  builder: (_) => _CreateAccount(profile: profile),
);

class _CreateAccount extends ConsumerStatefulWidget {
  const _CreateAccount({required this.profile});

  final FinanceProfile profile;

  @override
  ConsumerState<_CreateAccount> createState() => _CreateAccountState();
}

class _CreateAccountState extends ConsumerState<_CreateAccount>
    with AuthFormState {
  late final _kinds = accountKindsOf(widget.profile.template);
  late AccountKind _kind = _kinds.first;
  late final _currencyField = TextEditingController(
    text: widget.profile.baseCurrency,
  );
  final _name = TextEditingController();
  final _opening = TextEditingController();

  /// Further currencies of the set besides the primary one.
  final _extra = <String>{};

  String get _primary => _currencyField.text.trim().toUpperCase();

  @override
  void dispose() {
    _currencyField.dispose();
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  /// The typed opening balance as a wire string, or null when left empty.
  String? get _openingWire {
    final text = _opening.text.trim().replaceAll(' ', '').replaceAll(',', '.');
    return text.isEmpty ? null : text;
  }

  Future<void> _create() => submit(() async {
    final opening = _openingWire;
    final primary = _primary;
    final extra = orderedCommodities(primary, _extra).skip(1).toList();
    final key = newIdempotencyKey();
    final account = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.accounts.createAccount(
            idempotencyKey: key,
            body: AccountCreate(
              profileId: widget.profile.id,
              kind: _kind,
              currency: primary,
              commodities: extra.isEmpty ? null : extra,
              name: _name.text.trim(),
              openingBalance: opening == null
                  ? null
                  : WireDecimal.parse(opening),
            ),
          ),
        );
    if (mounted) Navigator.pop(context, account);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.moneyAccountCreate,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonCreate,
      onSubmit: _create,
      children: [
        DropdownButtonFormField<AccountKind>(
          key: accountKindFieldKey,
          initialValue: _kind,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.moneyAccountKind),
          items: [
            for (final k in _kinds)
              DropdownMenuItem(value: k, child: Text(kindLabel(l, k))),
          ],
          onChanged: (v) => setState(() => _kind = v ?? _kind),
        ),
        TextFormField(
          key: accountNameFieldKey,
          controller: _name,
          maxLength: 100,
          decoration: InputDecoration(labelText: l.commonName),
          validator: (v) => _required(l, v),
        ),
        TextFormField(
          key: accountCurrencyFieldKey,
          controller: _currencyField,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: l.moneyAccountCurrency),
          onChanged: (_) => setState(() {}),
          validator: (v) => _currency.hasMatch(v?.trim().toUpperCase() ?? '')
              ? null
              : l.moneyAccountCurrencyInvalid,
        ),
        _CommodityChips(
          label: l.moneyAccountMoreCurrencies,
          codes: [
            for (final c in manualCurrencies)
              if (c != _primary) c,
          ],
          selected: _extra,
          onChanged: (code, on) =>
              setState(() => on ? _extra.add(code) : _extra.remove(code)),
        ),
        TextFormField(
          key: accountOpeningFieldKey,
          controller: _opening,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          decoration: InputDecoration(labelText: l.moneyAccountOpening),
          validator: (_) {
            final wire = _openingWire;
            return wire == null || _decimal.hasMatch(wire)
                ? null
                : l.moneyAccountOpeningInvalid;
          },
        ),
        const SizedBox(height: FynonaTokens.space4),
      ],
    );
  }
}

/// Chips of the currencies an account's set can hold: [fixed] is always in
/// it and cannot be taken out; the others toggle through [onChanged].
class _CommodityChips extends StatelessWidget {
  const _CommodityChips({
    required this.label,
    required this.codes,
    required this.selected,
    required this.onChanged,
    this.fixed,
  });

  final String label;
  final List<String> codes;
  final Set<String> selected;
  final String? fixed;
  final void Function(String code, bool on) onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: FynonaTypography.body.copyWith(
            color: context.fynonaColors.contentSecondary,
          ),
        ),
        const SizedBox(height: FynonaTokens.space4),
        Wrap(
          spacing: FynonaTokens.space8,
          runSpacing: FynonaTokens.space4,
          children: [
            for (final code in codes)
              FilterChip(
                key: accountCommodityKey(code),
                label: Text(code),
                selected: code == fixed || selected.contains(code),
                onSelected: code == fixed ? null : (on) => onChanged(code, on),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Changes the currency set of a manual [account] (DOM-20) and returns
/// true once saved. Its primary currency always stays; taking out a
/// currency the account has operations in is the server's `409`
/// `account.commodity_in_use`, shown in the dialog in words.
Future<bool?> showCommoditiesDialog(
  BuildContext context, {
  required Account account,
}) => showDialog<bool>(
  context: context,
  builder: (_) => _CommoditiesDialog(account: account),
);

class _CommoditiesDialog extends ConsumerStatefulWidget {
  const _CommoditiesDialog({required this.account});

  final Account account;

  @override
  ConsumerState<_CommoditiesDialog> createState() => _CommoditiesDialogState();
}

class _CommoditiesDialogState extends ConsumerState<_CommoditiesDialog>
    with AuthFormState {
  late final _set = {...widget.account.commodities};

  Future<void> _save() => submit(() async {
    final transport = ref.read(apiTransportProvider);
    final current = await transport.getMoneyAccount(widget.account.id);
    await transport.updateMoneyAccount(
      widget.account.id,
      AccountUpdate(
        commodities: orderedCommodities(current.value.currency, _set),
      ),
      etag: current.etag,
    );
    if (mounted) Navigator.pop(context, true);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final primary = widget.account.currency;
    return EditorDialog(
      title: l.moneyAccountCurrencies,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: _save,
      children: [
        _CommodityChips(
          label: l.moneyAccountPrimaryCurrency(primary),
          codes: orderedCommodities(primary, {
            ...manualCurrencies,
            ...widget.account.commodities,
          }),
          selected: _set,
          fixed: primary,
          onChanged: (code, on) =>
              setState(() => on ? _set.add(code) : _set.remove(code)),
        ),
        const SizedBox(height: FynonaTokens.space8),
      ],
    );
  }
}

/// «Обмін валют» inside one manual multi-currency [account] (DOM-14): what
/// leaves it, what arrives, both amounts as typed, and the day. The server
/// checks them; its refusal of an amount shows under that amount, anything
/// else under the form. Returns the booked operation.
Future<Transaction?> showExchangeDialog(
  BuildContext context, {
  required Account account,
}) => showDialog<Transaction>(
  context: context,
  builder: (_) => _ExchangeDialog(account: account),
);

class _ExchangeDialog extends ConsumerStatefulWidget {
  const _ExchangeDialog({required this.account});

  final Account account;

  @override
  ConsumerState<_ExchangeDialog> createState() => _ExchangeDialogState();
}

class _ExchangeDialogState extends ConsumerState<_ExchangeDialog>
    with AuthFormState {
  late final List<String> _codes = widget.account.commodities;
  late String _from = _codes.first;
  late String _to = _codes.length > 1 ? _codes[1] : _codes.first;
  final _fromAmount = TextEditingController();
  final _toAmount = TextEditingController();
  final _date = TextEditingController(text: wireDay(DateTime.now()));

  /// The server's refusals of `from` and `to`, by field.
  Map<String, String> _refused = const {};
  String? _sentBody;
  String _key = newIdempotencyKey();

  @override
  void dispose() {
    _fromAmount.dispose();
    _toAmount.dispose();
    _date.dispose();
    super.dispose();
  }

  /// The key for [body]: the one already sent when the body is the same,
  /// so a repeat is a replay (API-20).
  String _keyFor(Map<String, Object?> body) {
    final encoded = jsonEncode(body);
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    return _key;
  }

  Future<void> _save() => submit(() async {
    setState(() => _refused = const {});
    final day = DateTime.parse(_date.text.trim());
    final body = AccountExchangeCreate(
      from: Money(
        amount: WireDecimal.parse(amountWire(_fromAmount.text)),
        currency: _from,
      ),
      to: Money(
        amount: WireDecimal.parse(amountWire(_toAmount.text)),
        currency: _to,
      ),
      occurredAt: DateTime.utc(day.year, day.month, day.day, 12),
    );
    final key = _keyFor(body.toJson());
    try {
      final booked = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.accounts.createAccountExchange(
              id: widget.account.id,
              idempotencyKey: key,
              body: body,
            ),
          );
      if (mounted) Navigator.pop(context, booked);
    } on ApiProblemException catch (e) {
      final refused = _byLeg(e);
      if (refused == null) rethrow;
      if (mounted) setState(() => _refused = refused);
    }
  });

  /// The field errors of a `422` that all name `from` or `to`, by leg; null
  /// for any other failure.
  static Map<String, String>? _byLeg(ApiProblemException e) {
    final errors = e.problem.errors ?? const <ProblemFieldError>[];
    if (e.code != 'request.unprocessable' || errors.isEmpty) return null;
    final refused = <String, String>{};
    for (final error in errors) {
      final leg = error.field.split('/').where((s) => s.isNotEmpty).firstOrNull;
      if (leg == null || (leg != 'from' && leg != 'to')) return null;
      refused[leg] = [?refused[leg], error.detail].join('\n');
    }
    return refused;
  }

  Widget _currency(Key key, String label, String value, bool from) =>
      DropdownButtonFormField<String>(
        key: key,
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final c in _codes) DropdownMenuItem(value: c, child: Text(c)),
        ],
        onChanged: (v) => setState(() {
          if (v == null) return;
          from ? _from = v : _to = v;
        }),
        validator: (_) => !from && _from == _to
            ? AppLocalizations.of(context).exchangeSameCurrency
            : null,
      );

  Widget _amount(
    AppLocalizations l,
    Key key,
    TextEditingController controller,
    String label,
    String currency,
    String? refused,
  ) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      suffixText: currency,
      errorText: refused,
      errorMaxLines: 3,
    ),
    validator: (v) => _positiveDecimal.hasMatch(amountWire(v ?? ''))
        ? null
        : l.operationAmountInvalid,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EditorDialog(
      title: l.moneyAccountExchange,
      formKey: formKey,
      error: error,
      busy: busy,
      action: l.commonSave,
      onSubmit: _save,
      children: [
        _currency(exchangeFromCurrencyKey, l.exchangeFromCurrency, _from, true),
        _amount(
          l,
          exchangeFromAmountKey,
          _fromAmount,
          l.exchangeFromAmount,
          _from,
          _refused['from'],
        ),
        _currency(exchangeToCurrencyKey, l.exchangeToCurrency, _to, false),
        _amount(
          l,
          exchangeToAmountKey,
          _toAmount,
          l.exchangeToAmount,
          _to,
          _refused['to'],
        ),
        TextFormField(
          key: exchangeDateKey,
          controller: _date,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(labelText: l.operationDate),
          validator: (v) {
            final text = v?.trim() ?? '';
            return _day.hasMatch(text) && DateTime.tryParse(text) != null
                ? null
                : l.regimeDateInvalid;
          },
        ),
        const SizedBox(height: FynonaTokens.space4),
      ],
    );
  }
}
