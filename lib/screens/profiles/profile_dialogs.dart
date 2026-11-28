import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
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

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _currency = RegExp(r'^[A-Z0-9]{2,16}$');
final _decimal = RegExp(r'^-?[0-9]+(\.[0-9]+)?$');

String? _required(AppLocalizations l, String? value) =>
    (value?.trim() ?? '').isEmpty ? l.commonNameRequired : null;

/// A dialog form: [children] above the failure text, cancel and [action].
class _Editor extends StatelessWidget {
  const _Editor({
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
    return _Editor(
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
    return _Editor(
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
    final key = newIdempotencyKey();
    final account = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.accounts.createAccount(
            idempotencyKey: key,
            body: AccountCreate(
              profileId: widget.profile.id,
              kind: _kind,
              currency: _currencyField.text.trim().toUpperCase(),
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
    return _Editor(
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
          validator: (v) => _currency.hasMatch(v?.trim().toUpperCase() ?? '')
              ? null
              : l.moneyAccountCurrencyInvalid,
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
