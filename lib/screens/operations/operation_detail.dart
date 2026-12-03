import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/analytics.dart';
import '../../finance/links.dart';
import '../../finance/operations.dart';
import '../../finance/overview.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../links/link_widgets.dart';
import '../profiles/profile_labels.dart';
import 'operation_dialogs.dart';
import 'operation_labels.dart';
import 'receipt_widgets.dart';

const operationDetailKey = ValueKey('operation-detail');
const operationAmountKey = ValueKey('operation-amount');
const operationCategoryKey = ValueKey('operation-category');
const operationNoteKey = ValueKey('operation-note');
const operationEditKey = ValueKey('operation-edit');
const operationDeleteKey = ValueKey('operation-delete');
const operationNoteFieldKey = ValueKey('operation-note-field');
const operationTransfersKey = ValueKey('operation-transfers');
const operationLinkProfileKey = ValueKey('operation-link-profile');
const acquiringKey = ValueKey('acquiring');
const acquiringGrossKey = ValueKey('acquiring-gross');
const acquiringFeeKey = ValueKey('acquiring-fee');
const acquiringNetKey = ValueKey('acquiring-net');
const acquiringRrnKey = ValueKey('acquiring-rrn');
const acquiringCodeKey = ValueKey('acquiring-approval-code');
const acquiringQrKey = ValueKey('acquiring-qr');
const acquiringSettlementKey = ValueKey('acquiring-settlement');

/// One operation on its own screen (compact windows; CLI-13).
class OperationScreen extends StatelessWidget {
  const OperationScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SettingsPage(
      title: l.operationTitle,
      children: [
        OperationDetails(id: id, onDeleted: () => context.go(operationsPath)),
      ],
    );
  }
}

/// An operation (DOM-12): amount, account, category, counterparty,
/// description, note and source. Category and note change on every income
/// and expense; a manual income or expense is also edited and deleted
/// (DOM-15).
class OperationDetails extends ConsumerWidget {
  const OperationDetails({
    super.key,
    required this.id,
    required this.onDeleted,
  });

  final String id;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return switch (ref.watch(transactionProvider(id))) {
      AsyncData(:final value) => _Details(
        operation: value.value,
        onDeleted: onDeleted,
      ),
      AsyncError(:final error) => SectionBody(
        child: Row(
          children: [
            Expanded(child: AuthMessage(problemText(l, error), error: true)),
            TextButton(
              onPressed: () => ref.invalidate(transactionProvider(id)),
              child: Text(l.commonRetry),
            ),
          ],
        ),
      ),
      _ => const Padding(
        padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.operation, required this.onDeleted});

  final Transaction operation;
  final VoidCallback onDeleted;

  void _refresh(WidgetRef ref) {
    ref.invalidate(transactionProvider(operation.id));
    ref.read(operationsProvider.notifier).reload();
    refreshOverview(ref);
    refreshAnalytics(ref);
  }

  /// Patches the operation against the version read last; a `412` reloads
  /// it, so the next attempt goes against the new version.
  Future<void> _update(WidgetRef ref, TransactionUpdate update) async {
    try {
      final current = await ref.read(transactionProvider(operation.id).future);
      await ref
          .read(apiTransportProvider)
          .updateVersionedTransaction(operation.id, update, etag: current.etag);
    } finally {
      _refresh(ref);
    }
  }

  Future<void> _changeCategory(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final kind = categoryKindOf(operation.kind);
    if (kind == null) return;
    final category = await showCategoryPicker(
      context,
      profileId: operation.profileId,
      kind: kind,
      selected: operation.categoryId,
    );
    if (category == null) return;
    try {
      await _update(ref, TransactionUpdate(categoryId: category.id));
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
    }
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return showFormDialog<bool>(
      context,
      title: l.operationNote,
      fields: [
        DialogField(
          key: operationNoteFieldKey,
          label: l.operationNote,
          initialValue: operation.note,
        ),
      ],
      action: l.commonSave,
      errorText: problemText,
      run: (values) async {
        await _update(ref, TransactionUpdate(note: values.single));
        return true;
      },
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final updated = await showOperationEditor(context, editing: operation);
    if (updated != null) _refresh(ref);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final confirmed = await confirmAction(
      context,
      message: l.operationDeleteConfirm,
      action: l.commonDelete,
    );
    if (!confirmed) return;
    try {
      await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.transactions.deleteTransaction(
              id: operation.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
      return;
    }
    ref.read(operationsProvider.notifier).reload();
    refreshAnalytics(ref);
    onDeleted();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final accounts = ref.watch(allAccountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final account = accounts.where((a) => a.id == operation.accountId);
    final category = categories
        .where((c) => c.id == operation.categoryId)
        .firstOrNull;
    final categorised = categoryKindOf(operation.kind) != null;
    final manual =
        categorised &&
        operation.source == 'manual' &&
        isManual(account.firstOrNull);
    final amount = formatMoney(operation.amount);
    Widget field(String label, String value, {Key? key}) => ListTile(
      key: key,
      title: Text(label),
      subtitle: Text(value.isEmpty ? l.operationNoValue : value),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(operationKindIcon(operation.kind)),
          title: Semantics(
            header: true,
            child: Text(
              operationTitle(l, operation, categoryName: category?.name),
              style: FynonaTypography.sectionTitle.copyWith(
                color: colors.contentPrimary,
              ),
            ),
          ),
          subtitle: Text(
            [
              operationKindLabel(l, operation.kind),
              formatDay(context, operation.localDate),
              if (operation.status == OperationStatus.pending)
                l.operationPending,
            ].join(' · '),
          ),
        ),
        SectionBody(
          child: Semantics(
            label: l.operationAmountLabel(amount),
            excludeSemantics: true,
            child: Text(
              amount,
              key: operationAmountKey,
              style: FynonaTypography.title.copyWith(
                color: amountColor(colors, operation.amount),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        field(l.operationAccount, account.firstOrNull?.name ?? ''),
        ListTile(
          key: operationCategoryKey,
          title: Text(l.operationCategory),
          subtitle: Text(
            [
              category?.name ?? l.operationNoValue,
              categorySourceLabel(l, operation.categorySource),
            ].join(' · '),
          ),
          trailing: categorised ? const Icon(Icons.edit_rounded) : null,
          onTap: categorised ? () => _changeCategory(context, ref) : null,
        ),
        field(l.operationCounterparty, operation.counterparty),
        field(l.operationDescription, operation.description),
        ListTile(
          key: operationNoteKey,
          title: Text(l.operationNote),
          subtitle: Text(
            operation.note.isEmpty ? l.operationNoValue : operation.note,
          ),
          trailing: const Icon(Icons.edit_note_rounded),
          onTap: () => _editNote(context, ref),
        ),
        field(l.operationSource, operationSourceLabel(l, operation.source)),
        if (operation.acquiring case final details?)
          _Acquiring(operation: operation, details: details),
        if (operation.receipt case final receipt?)
          ReceiptSection(receipt: receipt),
        _Transfers(operation: operation),
        if (manual)
          SectionBody(
            child: Wrap(
              spacing: FynonaTokens.space8,
              runSpacing: FynonaTokens.space8,
              children: [
                OutlinedButton.icon(
                  key: operationEditKey,
                  icon: const Icon(Icons.edit_rounded),
                  label: Text(l.operationEdit),
                  onPressed: () => _edit(context, ref),
                ),
                OutlinedButton.icon(
                  key: operationDeleteKey,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l.commonDelete),
                  onPressed: () => _delete(context, ref),
                ),
              ],
            ),
          )
        else
          SectionBody(
            child: Text(
              l.operationReadOnlyHint,
              style: FynonaTypography.caption.copyWith(
                color: colors.contentSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// An acquiring payment or refund (DOM-50, DOM-51): gross, fee and net as
/// the server wrote them in the operation's currency, the card references,
/// and the settlement that pays it out, which opens on tap.
class _Acquiring extends ConsumerWidget {
  const _Acquiring({required this.operation, required this.details});

  final Transaction operation;
  final AcquiringDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final currency = operation.amount.currency;
    final settlementId = details.settlementOperationId;
    final settlement = settlementId == null
        ? null
        : ref.watch(transactionProvider(settlementId)).value?.value;
    Widget field(String label, String value, Key key) => ListTile(
      key: key,
      title: Text(label),
      subtitle: Text(value.isEmpty ? l.operationNoValue : value),
    );
    return Column(
      key: acquiringKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.acquiringTitle),
        field(
          l.acquiringGross,
          '${details.gross} $currency',
          acquiringGrossKey,
        ),
        field(l.acquiringFee, '${details.fee} $currency', acquiringFeeKey),
        field(l.acquiringNet, '${details.net} $currency', acquiringNetKey),
        field(l.acquiringRrn, details.rrn, acquiringRrnKey),
        if (details.approvalCode.isNotEmpty)
          field(
            l.acquiringApprovalCode,
            details.approvalCode,
            acquiringCodeKey,
          ),
        if (details.shortQrId.isNotEmpty)
          field(l.acquiringQrDesk, details.shortQrId, acquiringQrKey),
        Semantics(
          onTapHint: settlementId == null ? null : l.acquiringSettlementOpen,
          child: ListTile(
            key: acquiringSettlementKey,
            leading: const Icon(Icons.account_balance_rounded),
            title: Text(l.acquiringSettlement),
            subtitle: Text(switch ((settlementId, settlement)) {
              (null, _) => l.acquiringUnsettled,
              (_, final t?) => [
                formatMoney(t.amount),
                formatDay(context, t.localDate),
                if (t.counterparty.isNotEmpty) t.counterparty,
              ].join(' · '),
              _ => l.linkLegOpen,
            }),
            trailing: settlementId == null
                ? null
                : const Icon(Icons.chevron_right_rounded),
            onTap: settlementId == null
                ? null
                : () => context.go(operationPath(settlementId)),
          ),
        ),
      ],
    );
  }
}

/// The links of an operation (DOM-40…DOM-44): the server's suggestions and
/// the active or past links with what each status allows, and a link to an
/// operation of another profile for an income or expense that has none.
class _Transfers extends ConsumerWidget {
  const _Transfers({required this.operation});

  final Transaction operation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final links = ref.watch(operationLinksProvider(operation.id));
    final items = links.value ?? const <Link>[];
    final linkable =
        categoryKindOf(operation.kind) != null && !items.any(isActiveLink);
    return Column(
      key: operationTransfersKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.moreTransfers),
        if (links.hasError)
          SectionBody(
            child: AuthMessage(problemText(l, links.error!), error: true),
          )
        else if (links.isLoading && !links.hasValue)
          const LinearProgressIndicator()
        else if (items.isEmpty)
          SectionBody(
            child: Text(
              l.linksNone,
              style: FynonaTypography.caption.copyWith(
                color: context.fynonaColors.contentSecondary,
              ),
            ),
          ),
        for (final link in items) ...[
          LinkTile(link: link),
          if (link.type == LinkType.acquiring)
            for (final leg in link.legs)
              if (leg.operationId != operation.id) LinkLegTile(leg: leg),
        ],
        if (linkable)
          SectionBody(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: operationLinkProfileKey,
                icon: const Icon(Icons.compare_arrows_rounded),
                label: Text(l.linkCreate),
                onPressed: () => showInterProfileLinkDialog(context, operation),
              ),
            ),
          ),
      ],
    );
  }
}
