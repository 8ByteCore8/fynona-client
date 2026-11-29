import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/operations.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
import '../profiles/profile_labels.dart';
import 'operation_labels.dart';

const operationSubmitKey = ValueKey('operation-submit');
const operationAccountFieldKey = ValueKey('operation-account');
const operationKindFieldKey = ValueKey('operation-kind');
const operationAmountFieldKey = ValueKey('operation-amount-field');
const operationDateFieldKey = ValueKey('operation-date');
const operationPickDateKey = ValueKey('operation-pick-date');
const operationCategoryFieldKey = ValueKey('operation-category-field');
const operationDescriptionFieldKey = ValueKey('operation-description');
const operationCounterpartyFieldKey = ValueKey('operation-counterparty');
const filterAccountKey = ValueKey('filter-account');
const filterCategoryKey = ValueKey('filter-category');
const filterKindKey = ValueKey('filter-kind');
const filterDatesKey = ValueKey('filter-dates');
const filterApplyKey = ValueKey('filter-apply');
const filterResetKey = ValueKey('filter-reset');

ValueKey<String> categoryChoiceKey(String id) => ValueKey('category-pick-$id');

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _positiveDecimal = RegExp(r'^[0-9]+(\.[0-9]+)?$');

/// The typed amount as a wire string: spaces dropped, a comma read as the
/// decimal point; the client never computes with it (CLI-1).
String amountWire(String text) =>
    text.trim().replaceAll(' ', '').replaceAll(',', '.');

/// The categories of [profileId] that fit [kind], as an indented tree;
/// «Неразобранное» (no kind) fits both.
List<(Category, int)> categoriesFor(
  List<Category> all,
  String profileId,
  CategoryKind kind,
) => categoryTree([
  for (final c in all)
    if (c.profileId == profileId && (c.kind == null || c.kind == kind)) c,
]);

/// The text of a category in a picker, indented by its depth.
String indentedName(Category c, int depth) => '${'  ' * depth}${c.name}';

/// Creates a manual income or expense (DOM-15, DOM-16) and returns it, or,
/// with [editing], changes a manual one. The key of a request is kept while
/// the user sends the same request again, so a repeat is a replay (API-20).
Future<Transaction?> showOperationEditor(
  BuildContext context, {
  Transaction? editing,
}) => showDialog<Transaction>(
  context: context,
  builder: (_) => _OperationEditor(editing: editing),
);

class _OperationEditor extends ConsumerStatefulWidget {
  const _OperationEditor({this.editing});

  final Transaction? editing;

  @override
  ConsumerState<_OperationEditor> createState() => _OperationEditorState();
}

class _OperationEditorState extends ConsumerState<_OperationEditor>
    with AuthFormState {
  late final Transaction? _old = widget.editing;
  late String? _accountId = _old?.accountId;
  late TransactionCreateKind _kind = _old?.kind == OperationKind.income
      ? TransactionCreateKind.income
      : TransactionCreateKind.expense;
  late String? _categoryId = _old?.categoryId;
  late final _amount = TextEditingController(
    text: switch (_old) {
      null => '',
      final t => '${t.amount.amount}'.replaceFirst('-', ''),
    },
  );
  late final _date = TextEditingController(
    text: _old?.localDate ?? wireDay(DateTime.now()),
  );
  late final _description = TextEditingController(
    text: _old?.description ?? '',
  );
  late final _counterparty = TextEditingController(
    text: _old?.counterparty ?? '',
  );
  String? _sentBody;
  String _key = newIdempotencyKey();

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    _description.dispose();
    _counterparty.dispose();
    super.dispose();
  }

  CategoryKind get _categoryKind => _kind == TransactionCreateKind.income
      ? CategoryKind.income
      : CategoryKind.expense;

  /// Applies a new account or kind and drops the chosen category when it no
  /// longer fits them, so the request carries what the form shows.
  void _choose({String? accountId, TransactionCreateKind? kind}) {
    setState(() {
      _accountId = accountId ?? _accountId;
      _kind = kind ?? _kind;
      final account = (ref.read(allAccountsProvider).value ?? const [])
          .where((a) => a.id == _accountId)
          .firstOrNull;
      final fits =
          account != null &&
          categoriesFor(
            ref.read(categoriesProvider).value ?? const [],
            account.profileId,
            _categoryKind,
          ).any((e) => e.$1.id == _categoryId);
      if (!fits) _categoryId = null;
    });
  }

  /// The key for [body]: the one already sent when the body is the same.
  String _keyFor(Map<String, Object?> body) {
    final encoded = jsonEncode(body);
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    return _key;
  }

  /// Noon UTC of the chosen day: the same local date for UA residency.
  DateTime get _occurredAt {
    final d = DateTime.parse(_date.text.trim());
    return DateTime.utc(d.year, d.month, d.day, 12);
  }

  Future<void> _save() => submit(() async {
    final transport = ref.read(apiTransportProvider);
    final old = _old;
    final amount = WireDecimal.parse(amountWire(_amount.text));
    final Transaction result;
    if (old == null) {
      final body = TransactionCreate(
        accountId: _accountId!,
        kind: _kind,
        amount: amount,
        occurredAt: _occurredAt,
        categoryId: _categoryId,
        description: _description.text.trim(),
        counterparty: _counterparty.text.trim(),
      );
      final key = _keyFor(body.toJson());
      result = await transport.call(
        (api) =>
            api.transactions.createTransaction(idempotencyKey: key, body: body),
      );
    } else {
      final current = await transport.getVersionedTransaction(old.id);
      final updated = await transport.updateVersionedTransaction(
        old.id,
        TransactionUpdate(
          kind: _kind == TransactionCreateKind.income
              ? TransactionUpdateKind.income
              : TransactionUpdateKind.expense,
          amount: amount,
          occurredAt: _date.text.trim() == old.localDate ? null : _occurredAt,
          categoryId: _categoryId,
          description: _description.text.trim(),
          counterparty: _counterparty.text.trim(),
        ),
        etag: current.etag,
      );
      result = updated.value;
    }
    if (mounted) Navigator.pop(context, result);
  });

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date.text) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) _date.text = wireDay(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(selectedProfileProvider);
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final accounts = [
      for (final a in allAccounts)
        if (isManual(a) &&
            (!a.archived || a.id == _accountId) &&
            (_old != null || profile == null || a.profileId == profile))
          a,
    ];
    _accountId ??= accounts.firstOrNull?.id;
    final account = accounts.where((a) => a.id == _accountId).firstOrNull;
    final categories = account == null
        ? const <(Category, int)>[]
        : categoriesFor(
            ref.watch(categoriesProvider).value ?? const [],
            account.profileId,
            _categoryKind,
          );
    final categoryId = categories.any((e) => e.$1.id == _categoryId)
        ? _categoryId
        : null;
    final error = this.error;
    return AlertDialog(
      title: Text(_old == null ? l.operationCreate : l.operationEdit),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: operationAccountFieldKey,
                initialValue: account?.id,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationAccount),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: _old != null ? null : (v) => _choose(accountId: v),
                validator: (v) => v == null ? l.operationAccountRequired : null,
              ),
              DropdownButtonFormField<TransactionCreateKind>(
                key: operationKindFieldKey,
                initialValue: _kind,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationKind),
                items: [
                  DropdownMenuItem(
                    value: TransactionCreateKind.expense,
                    child: Text(l.operationKindExpense),
                  ),
                  DropdownMenuItem(
                    value: TransactionCreateKind.income,
                    child: Text(l.operationKindIncome),
                  ),
                ],
                onChanged: (v) => _choose(kind: v),
              ),
              TextFormField(
                key: operationAmountFieldKey,
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l.operationAmount,
                  suffixText: account?.currency,
                ),
                validator: (v) => _positiveDecimal.hasMatch(amountWire(v ?? ''))
                    ? null
                    : l.operationAmountInvalid,
              ),
              TextFormField(
                key: operationDateFieldKey,
                controller: _date,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: l.operationDate,
                  suffixIcon: IconButton(
                    key: operationPickDateKey,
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
              DropdownButtonFormField<String?>(
                key: operationCategoryFieldKey,
                initialValue: categoryId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationCategory),
                items: [
                  DropdownMenuItem(child: Text(l.operationCategoryAuto)),
                  for (final (c, depth) in categories)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(indentedName(c, depth)),
                    ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              TextFormField(
                key: operationDescriptionFieldKey,
                controller: _description,
                maxLength: 500,
                decoration: InputDecoration(labelText: l.operationDescription),
              ),
              TextFormField(
                key: operationCounterpartyFieldKey,
                controller: _counterparty,
                maxLength: 200,
                decoration: InputDecoration(labelText: l.operationCounterparty),
              ),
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
          key: operationSubmitKey,
          onPressed: busy ? null : _save,
          child: Text(_old == null ? l.commonCreate : l.commonSave),
        ),
      ],
    );
  }
}

/// Picks a category of [profileId] for an operation of [kind]; the chosen
/// one is the user's choice that rules never overwrite (DOM-31).
Future<Category?> showCategoryPicker(
  BuildContext context, {
  required String profileId,
  required CategoryKind kind,
  String? selected,
}) => showDialog<Category>(
  context: context,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l = AppLocalizations.of(context);
      final value = ref.watch(categoriesProvider);
      final tree = categoriesFor(value.value ?? const [], profileId, kind);
      return SimpleDialog(
        title: Text(l.operationCategory),
        children: [
          if (value.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (value.hasError)
            Padding(
              padding: const EdgeInsetsDirectional.all(FynonaTokens.space16),
              child: AuthMessage(problemText(l, value.error!), error: true),
            ),
          for (final (c, depth) in tree)
            ListTile(
              key: categoryChoiceKey(c.id),
              contentPadding: EdgeInsetsDirectional.only(
                start: FynonaTokens.space24 + FynonaTokens.space16 * depth,
                end: FynonaTokens.space24,
              ),
              selected: c.id == selected,
              title: Text(c.name),
              trailing: c.id == selected
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(context, c),
            ),
        ],
      );
    },
  ),
);

/// The Операції filters in a bottom sheet (CLI-21): account, category,
/// kind and dates of the selected profile context.
Future<void> showOperationFilterSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _FilterSheet(),
    );

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late OperationFilter _filter = ref.read(operationFilterProvider);

  void _apply() {
    ref.read(operationFilterProvider.notifier).set(_filter);
    Navigator.pop(context);
  }

  OperationFilter _with({
    String? Function()? accountId,
    String? Function()? categoryId,
    OperationKind? Function()? kind,
    (String?, String?)? dates,
  }) => OperationFilter(
    accountId: accountId == null ? _filter.accountId : accountId(),
    categoryId: categoryId == null ? _filter.categoryId : categoryId(),
    kind: kind == null ? _filter.kind : kind(),
    from: dates == null ? _filter.from : dates.$1,
    to: dates == null ? _filter.to : dates.$2,
  );

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final from = DateTime.tryParse(_filter.from ?? '');
    final to = DateTime.tryParse(_filter.to ?? '');
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
      initialDateRange: from != null && to != null
          ? DateTimeRange(start: from, end: to)
          : null,
    );
    if (picked == null) return;
    setState(
      () =>
          _filter = _with(dates: (wireDay(picked.start), wireDay(picked.end))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(selectedProfileProvider);
    bool inContext(String profileId) => profile == null || profileId == profile;
    final accounts = [
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        if (inContext(a.profileId)) a,
    ];
    final categories = categoryTree([
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (inContext(c.profileId)) c,
    ]);
    final from = _filter.from;
    final to = _filter.to;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.only(
          start: FynonaTokens.spaceContentInset,
          end: FynonaTokens.spaceContentInset,
          bottom:
              MediaQuery.viewInsetsOf(context).bottom + FynonaTokens.space16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l.operationsFilters, style: FynonaTypography.title),
            ),
            DropdownButtonFormField<String?>(
              key: filterAccountKey,
              initialValue: accounts.any((a) => a.id == _filter.accountId)
                  ? _filter.accountId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.operationAccount),
              items: [
                DropdownMenuItem(child: Text(l.operationsFilterAny)),
                for (final a in accounts)
                  DropdownMenuItem(value: a.id, child: Text(a.name)),
              ],
              onChanged: (v) =>
                  setState(() => _filter = _with(accountId: () => v)),
            ),
            DropdownButtonFormField<String?>(
              key: filterCategoryKey,
              initialValue: categories.any((e) => e.$1.id == _filter.categoryId)
                  ? _filter.categoryId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.operationCategory),
              items: [
                DropdownMenuItem(child: Text(l.operationsFilterAny)),
                for (final (c, depth) in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(indentedName(c, depth)),
                  ),
              ],
              onChanged: (v) =>
                  setState(() => _filter = _with(categoryId: () => v)),
            ),
            DropdownButtonFormField<OperationKind?>(
              key: filterKindKey,
              initialValue: _filter.kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.operationKind),
              items: [
                DropdownMenuItem(child: Text(l.operationsFilterAny)),
                for (final k in operationKinds)
                  DropdownMenuItem(
                    value: k,
                    child: Text(operationKindLabel(l, k)),
                  ),
              ],
              onChanged: (v) => setState(() => _filter = _with(kind: () => v)),
            ),
            ListTile(
              key: filterDatesKey,
              contentPadding: EdgeInsetsDirectional.zero,
              leading: const Icon(Icons.date_range_rounded),
              title: Text(l.operationsFilterDates),
              subtitle: Text(
                from == null && to == null
                    ? l.operationsFilterAny
                    : l.operationsFilterInterval(
                        formatDay(context, from ?? ''),
                        formatDay(context, to ?? ''),
                      ),
              ),
              trailing: from == null && to == null
                  ? null
                  : IconButton(
                      tooltip: l.operationsFilterClearDates,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () =>
                          setState(() => _filter = _with(dates: (null, null))),
                    ),
              onTap: _pickDates,
            ),
            const SizedBox(height: FynonaTokens.space8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: FynonaTokens.space8,
              children: [
                TextButton(
                  key: filterResetKey,
                  onPressed: () =>
                      setState(() => _filter = const OperationFilter()),
                  child: Text(l.operationsFilterReset),
                ),
                FilledButton(
                  key: filterApplyKey,
                  onPressed: _apply,
                  child: Text(l.operationsFilterApply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
