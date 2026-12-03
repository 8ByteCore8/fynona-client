import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/analytics.dart';
import '../../finance/finance.dart';
import '../../finance/imports.dart';
import '../../finance/links.dart';
import '../../finance/operations.dart';
import '../../finance/overview.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show categoriesFor, indentedName;
import '../profiles/profile_labels.dart';

const importAccountKey = ValueKey('import-account');
const importFormatKey = ValueKey('import-format');
const importPickKey = ValueKey('import-pick');
const importUploadKey = ValueKey('import-upload');
const importRereadKey = ValueKey('import-reread');
const importPostKey = ValueKey('import-post');
const importCountsKey = ValueKey('import-counts');
const importResultKey = ValueKey('import-result');
const importDoneKey = ValueKey('import-done');
const importNoAccountsKey = ValueKey('import-no-accounts');
const importCurrencyKey = ValueKey('import-currency');

ValueKey<String> importRowKey(int line) => ValueKey('import-row-$line');
ValueKey<String> importIncludeKey(int line) => ValueKey('import-include-$line');
ValueKey<String> importCategoryKey(int line) =>
    ValueKey('import-category-$line');
ValueKey<String> importMappingKey(MappingColumn column) =>
    ValueKey('import-mapping-${column.wire}');

/// Widest the import content grows on large windows.
const _maxContentWidth = 720.0;

/// Операції → Імпорт (DOM-16): a statement of a manual account (CSV or
/// Privat24 XLSX) is read by the server, its preview shows every row as
/// new, duplicate or invalid with the reason; the CSV column mapping the
/// server proposed can be changed and the file read again; new rows can be
/// left out or get another category; posting shows how many operations it
/// made. Nothing is parsed on the client (CLI-1).
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen>
    with AuthFormState {
  String? _accountId;
  ImportFormat _format = ImportFormat.csv;
  StatementFile? _file;

  /// The currency of a multi-currency account the rows are booked in; null
  /// takes each row's own currency column (ImportUpload.currency).
  String? _currency;

  /// The mapping the next upload sends: the proposal with the user's changes.
  Map<MappingColumn, String> _mapping = {};
  ImportPreview? _preview;

  /// New rows the user left out, by line.
  final _excluded = <int>{};

  /// Categories the user chose for new rows, by line.
  final _categories = <int, String>{};
  Import? _result;

  String? _sentUpload;
  String? _sentPost;
  String _uploadKey = newIdempotencyKey();
  String _postKey = newIdempotencyKey();

  /// The key of a request [body]: the one sent before when the user sends
  /// the same request again, so a repeat is a replay (API-20).
  String _keyFor(String body, {required bool upload}) {
    if (upload ? body != _sentUpload : body != _sentPost) {
      if (upload) {
        _sentUpload = body;
        _uploadKey = newIdempotencyKey();
      } else {
        _sentPost = body;
        _postKey = newIdempotencyKey();
      }
    }
    return upload ? _uploadKey : _postKey;
  }

  Future<void> _pick() async {
    final file = await ref.read(statementPickerProvider).pick();
    if (file == null || !mounted) return;
    setState(() {
      _file = file;
      _format = formatOfFile(file.name);
      _mapping = {};
      _preview = null;
      _sentUpload = null;
      error = null;
    });
  }

  Future<void> _upload() => submit(() async {
    final file = _file;
    if (file == null) return;
    final transport = ref.read(apiTransportProvider);
    final csv = _format == ImportFormat.csv;
    final mapping = csv ? _mapping : const <MappingColumn, String>{};
    String? column(MappingColumn c) => mapping[c];
    final key = _keyFor(
      jsonEncode({
        'account_id': _accountId,
        'format': _format.toJson(),
        'file': file.name,
        'size': file.bytes.length,
        'mapping': {for (final e in mapping.entries) e.key.wire: e.value},
        'currency': _currency,
      }),
      upload: true,
    );
    final created = await transport.call(
      (api) => api.imports.createImport(
        idempotencyKey: key,
        file: statementPart(file.bytes, file.name),
        accountId: _accountId!,
        format: _format,
        dateColumn: column(MappingColumn.date),
        amountColumn: column(MappingColumn.amount),
        debitColumn: column(MappingColumn.debit),
        creditColumn: column(MappingColumn.credit),
        currencyColumn: column(MappingColumn.currency),
        descriptionColumn: column(MappingColumn.description),
        counterpartyColumn: column(MappingColumn.counterparty),
        externalIdColumn: column(MappingColumn.externalId),
        currency: _currency,
      ),
    );
    final preview = await transport.call(
      (api) => api.imports.getImport(id: created.id),
    );
    if (!mounted) return;
    final proposed = preview.mapping;
    setState(() {
      _preview = preview;
      _excluded.clear();
      _categories.clear();
      // The upload is done: the next one starts a new preview and a new key.
      _sentUpload = null;
      _sentPost = null;
      _mapping = {
        if (proposed != null)
          for (final c in MappingColumn.values) c: ?c.of(proposed),
      };
    });
  });

  Future<void> _post() => submit(() async {
    final preview = _preview!;
    final newLines = [
      for (final r in preview.rows)
        if (r.status == ImportRowStatus.new2) r.line,
    ];
    final chosen = [
      for (final line in newLines)
        if (!_excluded.contains(line)) line,
    ];
    if (chosen.isEmpty) return;
    final overrides = [
      for (final line in chosen)
        if (_categories[line] case final id?)
          ImportPostCategoriesItem(line: line, categoryId: id),
    ];
    final body = ImportPost(
      rows: _excluded.isEmpty ? null : chosen,
      categories: overrides.isEmpty ? null : overrides,
    );
    final key = _keyFor(jsonEncode(body.toJson()), upload: false);
    try {
      final result = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.imports.postImport(
              id: preview.id,
              idempotencyKey: key,
              body: body,
            ),
          );
      if (!mounted) return;
      setState(() => _result = result);
      ref.read(operationsProvider.notifier).reload();
      ref.read(linksProvider.notifier).reload();
      ref.read(reconciliationProvider.notifier).reload();
      refreshOverview(ref);
      refreshAnalytics(ref);
    } on ApiProblemException catch (e) {
      if (e.code == 'import.expired' && mounted) {
        setState(() {
          _preview = null;
          _sentUpload = null;
          _sentPost = null;
        });
      }
      rethrow;
    }
  });

  String _errorText(AppLocalizations l, Object e) =>
      e is ApiProblemException && e.code == 'import.expired'
      ? l.importExpired
      : problemText(l, e);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final result = _result;
    final preview = _preview;
    final List<Widget> body;
    if (result != null) {
      body = [_Result(result: result)];
    } else {
      body = [
        _source(context, l),
        if (preview != null) ..._previewSection(context, l, preview),
      ];
    }
    return Scaffold(
      backgroundColor: colors.backgroundBase,
      appBar: AppBar(
        backgroundColor: colors.backgroundBase,
        title: Semantics(header: true, child: Text(l.importTitle)),
      ),
      body: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: CustomScrollView(
            slivers: [
              ...body,
              SliverPadding(
                padding: EdgeInsetsDirectional.only(
                  bottom:
                      MediaQuery.paddingOf(context).bottom +
                      FynonaTokens.space24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The account, the format and the file, then «read».
  Widget _source(BuildContext context, AppLocalizations l) {
    final selected = ref.watch(selectedProfileProvider);
    final profiles =
        ref.watch(financeProfilesProvider).value ?? const <FinanceProfile>[];
    final open = {
      for (final p in profiles)
        if (selected == null ? !p.archived : p.id == selected) p.id,
    };
    final accounts = [
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        if (isManual(a) && !a.archived && open.contains(a.profileId)) a,
    ];
    if (!accounts.any((a) => a.id == _accountId)) {
      _accountId = accounts.firstOrNull?.id;
    }
    final codes =
        accounts.where((a) => a.id == _accountId).firstOrNull?.commodities ??
        const <String>[];
    if (codes.length < 2 || !codes.contains(_currency)) _currency = null;
    final error = this.error;
    final file = _file;
    final locked = _preview != null;
    return SliverToBoxAdapter(
      child: SectionBody(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (accounts.isEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    vertical: FynonaTokens.space16,
                  ),
                  child: Text(l.importNoAccounts, key: importNoAccountsKey),
                ),
              DropdownButtonFormField<String>(
                key: importAccountKey,
                initialValue: _accountId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationAccount),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(
                      value: a.id,
                      child: Text(
                        [a.name, a.commodities.join(', ')].join(' · '),
                      ),
                    ),
                ],
                onChanged: locked
                    ? null
                    : (v) => setState(() {
                        _accountId = v;
                        _sentUpload = null;
                      }),
                validator: (v) => v == null ? l.operationAccountRequired : null,
              ),
              if (codes.length > 1)
                DropdownButtonFormField<String?>(
                  key: importCurrencyKey,
                  initialValue: _currency,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.importCurrency),
                  items: [
                    DropdownMenuItem(child: Text(l.importCurrencyFromFile)),
                    for (final c in codes)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          _currency = v;
                          _sentUpload = null;
                        }),
                ),
              DropdownButtonFormField<String>(
                key: importFormatKey,
                initialValue: _format.toJson(),
                isExpanded: true,
                decoration: InputDecoration(labelText: l.importFormat),
                items: [
                  DropdownMenuItem(
                    value: ImportFormat.csv.toJson(),
                    child: Text(l.importFormatCsv),
                  ),
                  DropdownMenuItem(
                    value: ImportFormat.privat24Xlsx.toJson(),
                    child: Text(l.importFormatPrivat24),
                  ),
                ],
                onChanged: locked
                    ? null
                    : (v) => setState(() {
                        _format = ImportFormat.fromJson(v);
                        _mapping = {};
                      }),
              ),
              const SizedBox(height: FynonaTokens.space8),
              Wrap(
                spacing: FynonaTokens.space8,
                runSpacing: FynonaTokens.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: importPickKey,
                    icon: const Icon(Icons.attach_file_rounded),
                    label: Text(l.importPick),
                    onPressed: busy ? null : _pick,
                  ),
                  Text(
                    file?.name ?? l.importNoFile,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: FynonaTokens.space8,
                  ),
                  child: AuthMessage(_errorText(l, error), error: true),
                ),
              if (!locked)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: FynonaTokens.space8,
                  ),
                  child: FilledButton(
                    key: importUploadKey,
                    onPressed: busy || file == null || accounts.isEmpty
                        ? null
                        : _upload,
                    child: Text(l.importUpload),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The counts, the mapping of a CSV, the rows and «post».
  List<Widget> _previewSection(
    BuildContext context,
    AppLocalizations l,
    ImportPreview preview,
  ) {
    final counts = preview.counts;
    final account = (ref.watch(allAccountsProvider).value ?? const <Account>[])
        .where((a) => a.id == preview.accountId)
        .firstOrNull;
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final chosen = [
      for (final r in preview.rows)
        if (r.status == ImportRowStatus.new2 && !_excluded.contains(r.line)) r,
    ].length;
    return [
      SliverToBoxAdapter(
        child: SectionBody(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              top: FynonaTokens.space16,
            ),
            child: Text(
              l.importCounts(counts.new2, counts.duplicate, counts.invalid),
              key: importCountsKey,
            ),
          ),
        ),
      ),
      if (preview.format == ImportFormat.csv && preview.mapping != null)
        SliverToBoxAdapter(child: _mappingSection(l, preview)),
      SliverToBoxAdapter(child: SectionTitle(l.importRows)),
      SliverList.builder(
        itemCount: preview.rows.length,
        itemBuilder: (context, i) {
          final row = preview.rows[i];
          final kind = '${row.amount?.amount}'.startsWith('-')
              ? CategoryKind.expense
              : CategoryKind.income;
          return _RowTile(
            row: row,
            included: !_excluded.contains(row.line),
            categories: account == null
                ? const []
                : categoriesFor(categories, account.profileId, kind),
            categoryId: _categories[row.line] ?? row.categoryId,
            onIncluded: (v) => setState(
              () => v ? _excluded.remove(row.line) : _excluded.add(row.line),
            ),
            onCategory: (id) => setState(() {
              if (id != null) _categories[row.line] = id;
            }),
          );
        },
      ),
      SliverToBoxAdapter(
        child: SectionBody(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              top: FynonaTokens.space16,
            ),
            child: FilledButton(
              key: importPostKey,
              onPressed: busy || chosen == 0 ? null : _post,
              child: Text(l.importPost(chosen)),
            ),
          ),
        ),
      ),
    ];
  }

  /// The columns the server proposed for a CSV, each changeable to another
  /// column of the file; «read again» uploads the file with them.
  Widget _mappingSection(AppLocalizations l, ImportPreview preview) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(l.importMapping),
      SectionBody(
        child: Wrap(
          spacing: FynonaTokens.space12,
          children: [
            for (final c in MappingColumn.values)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: DropdownButtonFormField<String>(
                  key: importMappingKey(c),
                  initialValue: _mapping[c],
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: mappingColumnLabel(l, c),
                  ),
                  items: [
                    DropdownMenuItem(child: Text(l.importColumnNone)),
                    for (final name in preview.columns)
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          if (v == null) {
                            _mapping.remove(c);
                          } else {
                            _mapping[c] = v;
                          }
                        }),
                ),
              ),
          ],
        ),
      ),
      SectionBody(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: importRereadKey,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l.importReread),
            onPressed: busy ? null : _upload,
          ),
        ),
      ),
    ],
  );
}

/// The name of a CSV column role.
String mappingColumnLabel(AppLocalizations l, MappingColumn c) => switch (c) {
  MappingColumn.date => l.importColumnDate,
  MappingColumn.amount => l.importColumnAmount,
  MappingColumn.debit => l.importColumnDebit,
  MappingColumn.credit => l.importColumnCredit,
  MappingColumn.currency => l.importColumnCurrency,
  MappingColumn.description => l.importColumnDescription,
  MappingColumn.counterparty => l.importColumnCounterparty,
  MappingColumn.externalId => l.importColumnExternalId,
};

/// The name of a row status.
String rowStatusLabel(AppLocalizations l, ImportRowStatus status) =>
    switch (status) {
      ImportRowStatusKnown(:final value) => switch (value) {
        ImportRowStatusValue.new2 => l.importStatusNew,
        ImportRowStatusValue.duplicate => l.importStatusDuplicate,
        ImportRowStatusValue.invalid => l.importStatusInvalid,
      },
      ImportRowStatusUnknown(:final rawValue) => rawValue,
    };

/// Why a row is not new, by the server's reason code; an unknown reason
/// shows the server's detail or its code.
String rowReasonLabel(AppLocalizations l, ImportRow row) =>
    switch (row.reason) {
      'date_missing' => l.importReasonDateMissing,
      'date_invalid' => l.importReasonDateInvalid,
      'amount_missing' => l.importReasonAmountMissing,
      'amount_invalid' => l.importReasonAmountInvalid,
      'amount_zero' => l.importReasonAmountZero,
      'debit_and_credit' => l.importReasonDebitAndCredit,
      'currency_invalid' => l.importReasonCurrencyInvalid,
      'currency_mismatch' => l.importReasonCurrencyMismatch,
      'currency_missing' => l.importReasonCurrencyMissing,
      'scale_exceeded' => l.importReasonScaleExceeded,
      'mapping_incomplete' => l.importReasonMappingIncomplete,
      'already_imported' => l.importReasonAlreadyImported,
      'repeated_in_file' => l.importReasonRepeatedInFile,
      null => '',
      final other => row.detail ?? other,
    };

/// One preview row: line, date, texts and amount as the server read them,
/// its status with the reason; a new row can be left out and given another
/// category.
class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.row,
    required this.included,
    required this.categories,
    required this.categoryId,
    required this.onIncluded,
    required this.onCategory,
  });

  final ImportRow row;
  final bool included;
  final List<(Category, int)> categories;
  final String? categoryId;
  final ValueChanged<bool> onIncluded;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final isNew = row.status == ImportRowStatus.new2;
    final title = [
      row.counterparty,
      row.description,
    ].firstWhere((s) => s.isNotEmpty, orElse: () => l.operationNoValue);
    final occurred = row.occurredAt;
    final details = [
      l.importLine(row.line),
      if (occurred != null) formatDateTime(context, occurred),
      rowStatusLabel(l, row.status),
      if (!isNew) rowReasonLabel(l, row),
    ].where((s) => s.isNotEmpty).join(' · ');
    final amount = row.amount;
    final amountText = amount == null
        ? null
        : Text(
            formatMoney(amount),
            style: FynonaTypography.rowTitle.copyWith(
              color: c.contentPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );
    // Large text puts the amount under the title, so nothing is cut (CLI-41).
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >
        FynonaTokens.textScaleStackRowsAt;
    return Padding(
      key: importRowKey(row.line),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: FynonaTokens.spaceGutter,
        vertical: FynonaTokens.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              children: [
                if (isNew)
                  Checkbox(
                    key: importIncludeKey(row.line),
                    value: included,
                    onChanged: (v) => onIncluded(v ?? false),
                  )
                else
                  Padding(
                    padding: const EdgeInsetsDirectional.all(
                      FynonaTokens.space12,
                    ),
                    child: Icon(
                      row.status == ImportRowStatus.duplicate
                          ? Icons.content_copy_rounded
                          : Icons.error_outline_rounded,
                      size: FynonaTokens.sizeAvatarIcon,
                      color: c.contentSecondary,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FynonaTypography.rowTitle.copyWith(
                          color: isNew ? c.contentPrimary : c.contentSecondary,
                        ),
                      ),
                      if (stacked) ?amountText,
                      Text(
                        details,
                        style: FynonaTypography.caption.copyWith(
                          color: c.contentSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (amountText != null && !stacked) ...[
                  const SizedBox(width: FynonaTokens.spaceRowGap),
                  amountText,
                ],
              ],
            ),
          ),
          if (isNew && included && categories.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: FynonaTokens.sizeTouchTarget,
              ),
              child: DropdownButtonFormField<String>(
                key: importCategoryKey(row.line),
                initialValue: categories.any((e) => e.$1.id == categoryId)
                    ? categoryId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l.operationCategory,
                  isDense: true,
                ),
                items: [
                  for (final (cat, depth) in categories)
                    DropdownMenuItem(
                      value: cat.id,
                      child: Text(indentedName(cat, depth)),
                    ),
                ],
                onChanged: onCategory,
              ),
            ),
        ],
      ),
    );
  }
}

/// What posting made: the count of new operations and what was skipped.
class _Result extends StatelessWidget {
  const _Result({required this.result});

  final Import result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final counts = result.counts;
    return SliverToBoxAdapter(
      child: SectionBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: FynonaTokens.space24),
            Semantics(
              liveRegion: true,
              child: Text(
                l.importPosted(counts.posted),
                key: importResultKey,
                style: FynonaTypography.sectionTitle.copyWith(
                  color: context.fynonaColors.contentPrimary,
                ),
              ),
            ),
            Text(l.importSkipped(counts.duplicate, counts.invalid)),
            const SizedBox(height: FynonaTokens.space16),
            FilledButton(
              key: importDoneKey,
              onPressed: () => context.go(operationsPath),
              child: Text(l.importToOperations),
            ),
          ],
        ),
      ),
    );
  }
}
