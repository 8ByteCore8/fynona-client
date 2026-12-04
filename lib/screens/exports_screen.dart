import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../account/account.dart';
import '../finance/exports.dart';
import '../finance/finance.dart';
import '../finance/operations.dart';
import '../l10n/gen/app_localizations.dart';
import '../shell/router.dart';
import 'account/account_widgets.dart';
import 'account/subscription_screen.dart';
import 'auth/auth_widgets.dart';
import 'operations/operation_dialogs.dart' show indentedName;
import 'operations/operation_labels.dart';
import 'profiles/profile_labels.dart';

const exportsNewKey = ValueKey('exports-new');
const exportsEmptyKey = ValueKey('exports-empty');
const exportProfileKey = ValueKey('export-profile');
const exportAccountKey = ValueKey('export-account');
const exportCategoryKey = ValueKey('export-category');
const exportKindKey = ValueKey('export-kind');
const exportDatesKey = ValueKey('export-dates');
const exportSubmitKey = ValueKey('export-submit');

/// Key of the row of export [id].
ValueKey<String> exportRowKey(String id) => ValueKey('export-$id');

/// Key of the download button of export [id].
ValueKey<String> exportDownloadKey(String id) =>
    ValueKey('export-download-$id');

/// Key of the choice of [format] in the new-export form.
ValueKey<String> exportFormatKey(String format) =>
    ValueKey('export-format-$format');

/// The filters a new export starts with; every field null is «everything»
/// (the meaning of `GET /v1/transactions`, API-33).
final class ExportDraft {
  const ExportDraft({
    this.profileId,
    this.accountId,
    this.categoryId,
    this.kind,
    this.from,
    this.to,
  });

  /// The Операції context: the selected profile and its filters.
  factory ExportDraft.of(String? profileId, OperationFilter filter) =>
      ExportDraft(
        profileId: profileId,
        accountId: filter.accountId,
        categoryId: filter.categoryId,
        kind: filter.kind?.toJson(),
        from: filter.from,
        to: filter.to,
      );

  factory ExportDraft.fromQuery(Map<String, String> query) => ExportDraft(
    profileId: query['profile_id'],
    accountId: query['account_id'],
    categoryId: query['category_id'],
    kind: query['kind'],
    from: query['from'],
    to: query['to'],
  );

  final String? profileId;
  final String? accountId;
  final String? categoryId;
  final String? kind;
  final String? from;
  final String? to;

  Map<String, String> toQuery() => {
    'profile_id': ?profileId,
    'account_id': ?accountId,
    'category_id': ?categoryId,
    'kind': ?kind,
    'from': ?from,
    'to': ?to,
  };

  TransactionExportRequest request(ExportFormat format) =>
      TransactionExportRequest(
        format: format,
        profileId: profileId,
        accountId: accountId,
        categoryId: categoryId,
        kind: kind == null ? null : OperationKind.fromJson(kind),
        from: from,
        to: to,
      );
}

/// The new-export form pre-filled with [draft].
String newExportLocation(ExportDraft draft) =>
    Uri(path: newExportPath, queryParameters: draft.toQuery()).toString();

/// Opens the new-export form with the Операції context: the selected
/// profile and the current filters.
void openNewExport(BuildContext context, WidgetRef ref) => context.go(
  newExportLocation(
    ExportDraft.of(
      ref.read(selectedProfileProvider),
      ref.read(operationFilterProvider),
    ),
  ),
);

/// Ще → Вивантаження: the user's transaction exports with their state
/// (API-33), a download of each ready file and a new export.
class ExportsScreen extends ConsumerWidget {
  const ExportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SettingsPage(
      title: l.moreExports,
      children: [
        SectionBody(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              key: exportsNewKey,
              icon: const Icon(Icons.add_rounded),
              label: Text(l.exportsNew),
              onPressed: () => context.go(newExportPath),
            ),
          ),
        ),
        const SizedBox(height: FynonaTokens.space8),
        AsyncSection(
          provider: transactionExportsProvider,
          data: (items) => items.isEmpty
              ? SectionBody(
                  key: exportsEmptyKey,
                  child: AuthMessage(l.exportsEmpty),
                )
              : Column(
                  children: [for (final e in items) _ExportRow(export: e)],
                ),
        ),
      ],
    );
  }
}

class _ExportRow extends ConsumerStatefulWidget {
  const _ExportRow({required this.export});

  final TransactionExport export;

  @override
  ConsumerState<_ExportRow> createState() => _ExportRowState();
}

class _ExportRowState extends ConsumerState<_ExportRow> {
  bool _busy = false;

  Future<void> _download() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final where = await downloadTransactionExport(ref, widget.export);
      if (mounted && where != null) showNotice(context, l.commonSavedTo(where));
    } on ExportGoneException {
      if (mounted) showNotice(context, l.exportGone);
    } on ApiException catch (e) {
      if (mounted) {
        showNotice(context, linkRefused(e) ? l.exportGone : problemText(l, e));
        ref.invalidate(transactionExportsProvider);
      }
    } on Object {
      if (mounted) showNotice(context, l.commonSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final e = widget.export;
    final status = e.status;
    final (String text, bool failed) = switch (status) {
      TransactionExportStatusKnown(
        value: TransactionExportStatusValue.queued,
      ) =>
        (l.exportStatusQueued, false),
      TransactionExportStatusKnown(
        value: TransactionExportStatusValue.running,
      ) =>
        (l.exportStatusRunning, false),
      TransactionExportStatusKnown(
        value: TransactionExportStatusValue.succeeded,
      ) =>
        e.downloadUrl == null && e.expiresAt != null
            ? (l.exportGone, false)
            : (l.exportStatusReady(e.rows ?? 0), false),
      TransactionExportStatusKnown(
        value: TransactionExportStatusValue.failed,
      ) =>
        (exportErrorText(l, e.errorCode), true),
      TransactionExportStatusUnknown(:final rawValue) => (rawValue, false),
    };
    final ready =
        status ==
            const TransactionExportStatusKnown(
              TransactionExportStatusValue.succeeded,
            ) &&
        (e.downloadUrl != null || e.expiresAt == null);
    return ListTile(
      key: exportRowKey(e.id),
      leading: exportPending(e)
          ? const SizedBox.square(
              dimension: FynonaTokens.sizeAvatarIcon,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              failed ? Icons.error_outline_rounded : Icons.description_outlined,
              color: failed ? c.statusDanger : null,
            ),
      title: Text(
        l.exportRowTitle(
          e.format.toJson().toUpperCase(),
          formatDateTime(context, e.createdAt),
        ),
      ),
      subtitle: Text(
        text,
        style: failed ? TextStyle(color: c.statusDanger) : null,
      ),
      trailing: ready
          ? IconButton(
              key: exportDownloadKey(e.id),
              tooltip: l.accountExportDownload,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: FynonaTokens.sizeAvatarIcon,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded),
              onPressed: _busy ? null : _download,
            )
          : null,
    );
  }
}

/// Why an export failed, from its `error_code` (API-33).
String exportErrorText(AppLocalizations l, TransactionExportErrorCode? code) =>
    switch (code?.toJson()) {
      'export.too_large' => l.exportTooLarge,
      _ => l.exportFailed,
    };

/// The new-export form: format, profile, period and filters. Formats the
/// plan does not allow are shown locked and open the plan offer (MON-3,
/// MON-4); the server's `402` opens the same offer from any screen.
class NewExportScreen extends ConsumerStatefulWidget {
  const NewExportScreen({super.key, this.draft = const ExportDraft()});

  final ExportDraft draft;

  @override
  ConsumerState<NewExportScreen> createState() => _NewExportScreenState();
}

class _NewExportScreenState extends ConsumerState<NewExportScreen> {
  late ExportDraft _draft = widget.draft;
  ExportFormat? _format;
  bool _busy = false;
  Object? _error;

  ExportDraft _with({
    String? Function()? profileId,
    String? Function()? accountId,
    String? Function()? categoryId,
    String? Function()? kind,
    (String?, String?)? dates,
  }) {
    final profileChanged = profileId != null && profileId() != _draft.profileId;
    return ExportDraft(
      profileId: profileId == null ? _draft.profileId : profileId(),
      accountId: profileChanged
          ? null
          : accountId == null
          ? _draft.accountId
          : accountId(),
      categoryId: profileChanged
          ? null
          : categoryId == null
          ? _draft.categoryId
          : categoryId(),
      kind: kind == null ? _draft.kind : kind(),
      from: dates == null ? _draft.from : dates.$1,
      to: dates == null ? _draft.to : dates.$2,
    );
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final from = DateTime.tryParse(_draft.from ?? '');
    final to = DateTime.tryParse(_draft.to ?? '');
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
      () => _draft = _with(dates: (wireDay(picked.start), wireDay(picked.end))),
    );
  }

  void _offerPlan() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => PlanOfferSheet(
      entitlement: 'exports',
      onSeePlans: () {
        Navigator.pop(sheet);
        context.go(subscriptionPath);
      },
    ),
  );

  Future<void> _submit(ExportFormat format) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await startTransactionExport(
        ref,
        _draft.request(format),
        language: Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      showNotice(context, l.exportStarted);
      context.go(exportsPath);
    } on EntitlementExceededException {
      // The app shows the plan offer of every 402 (MON-4).
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final allowed = allowedExportFormats(ref.watch(entitlementsProvider).value);
    bool locked(ExportFormat f) =>
        allowed != null && !allowed.contains(f.toJson());
    final format =
        _format ?? exportFormats.where((f) => !locked(f)).firstOrNull;
    final profiles = [
      for (final p
          in ref.watch(financeProfilesProvider).value ??
              const <FinanceProfile>[])
        if (!p.archived || p.id == _draft.profileId) p,
    ];
    final profile = _draft.profileId;
    bool inScope(String profileId) => profile == null || profileId == profile;
    final accounts = [
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        if (inScope(a.profileId)) a,
    ];
    final categories = categoryTree([
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (inScope(c.profileId)) c,
    ]);
    final from = _draft.from;
    final to = _draft.to;
    final kind = _draft.kind == null
        ? null
        : OperationKind.fromJson(_draft.kind);
    return SettingsPage(
      title: l.exportsNew,
      children: [
        SectionTitle(l.exportFormat),
        SectionBody(
          child: Wrap(
            spacing: FynonaTokens.space8,
            runSpacing: FynonaTokens.space8,
            children: [
              for (final f in exportFormats)
                if (locked(f))
                  Tooltip(
                    message: l.exportFormatLocked(f.toJson().toUpperCase()),
                    child: ActionChip(
                      key: exportFormatKey(f.toJson()),
                      avatar: const Icon(Icons.lock_outline_rounded),
                      label: Text(f.toJson().toUpperCase()),
                      onPressed: _offerPlan,
                    ),
                  )
                else
                  ChoiceChip(
                    key: exportFormatKey(f.toJson()),
                    label: Text(f.toJson().toUpperCase()),
                    selected: f == format,
                    onSelected: (_) => setState(() => _format = f),
                  ),
            ],
          ),
        ),
        SectionTitle(l.operationsFilters),
        SectionBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String?>(
                key: exportProfileKey,
                initialValue: profiles.any((p) => p.id == profile)
                    ? profile
                    : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.exportProfile),
                items: [
                  DropdownMenuItem(child: Text(l.exportProfileAll)),
                  for (final p in profiles)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: (v) =>
                    setState(() => _draft = _with(profileId: () => v)),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey((exportAccountKey, profile)),
                initialValue: accounts.any((a) => a.id == _draft.accountId)
                    ? _draft.accountId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationAccount),
                items: [
                  DropdownMenuItem(child: Text(l.operationsFilterAny)),
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) =>
                    setState(() => _draft = _with(accountId: () => v)),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey((exportCategoryKey, profile)),
                initialValue:
                    categories.any((e) => e.$1.id == _draft.categoryId)
                    ? _draft.categoryId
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
                    setState(() => _draft = _with(categoryId: () => v)),
              ),
              DropdownButtonFormField<OperationKind?>(
                key: exportKindKey,
                initialValue: kind,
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
                onChanged: (v) =>
                    setState(() => _draft = _with(kind: () => v?.toJson())),
              ),
              ListTile(
                key: exportDatesKey,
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
                            setState(() => _draft = _with(dates: (null, null))),
                      ),
                onTap: _pickDates,
              ),
              if (_error case final error?)
                AuthMessage(problemText(l, error), error: true),
              const SizedBox(height: FynonaTokens.space16),
              FilledButton.icon(
                key: exportSubmitKey,
                icon: const Icon(Icons.download_rounded),
                label: Text(l.exportAction),
                onPressed: _busy || format == null
                    ? null
                    : () => _submit(format),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
