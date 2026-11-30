import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/links.dart';
import '../../finance/operations.dart';
import '../../finance/overview.dart' show noRetry;
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_labels.dart';
import '../profiles/profile_labels.dart';

ValueKey<String> linkTileKey(String id) => ValueKey('link-$id');
ValueKey<String> linkMenuKey(String id) => ValueKey('link-menu-$id');
ValueKey<String> linkLegKey(String operationId) =>
    ValueKey('link-leg-$operationId');
ValueKey<String> linkActionKey(LinkAction action) =>
    ValueKey('link-action-${action.name}');

const linkProfileFieldKey = ValueKey('link-profile');
const linkOperationFieldKey = ValueKey('link-operation');
const linkKindFieldKey = ValueKey('link-kind');
const linkSubmitKey = ValueKey('link-submit');

/// The kinds of a transfer between profiles, in the order of DOM-42.
const linkKinds = [
  LinkKind.profitWithdrawal,
  LinkKind.dividends,
  LinkKind.salary,
  LinkKind.other,
];

/// The name of a link kind (DOM-42); an unknown one shows its code.
String linkKindLabel(AppLocalizations l, LinkKind kind) => switch (kind) {
  LinkKindKnown(:final value) => switch (value) {
    LinkKindValue.profitWithdrawal => l.linkKindProfitWithdrawal,
    LinkKindValue.dividends => l.linkKindDividends,
    LinkKindValue.salary => l.linkKindSalary,
    LinkKindValue.other => l.linkKindOther,
  },
  LinkKindUnknown(:final rawValue) => rawValue,
};

/// The name of a link status (DOM-44); an unknown one shows its code.
String linkStatusLabel(AppLocalizations l, LinkStatus status) =>
    switch (status) {
      LinkStatusKnown(:final value) => switch (value) {
        LinkStatusValue.suggested => l.linkStatusSuggested,
        LinkStatusValue.auto => l.linkStatusAuto,
        LinkStatusValue.confirmed => l.linkStatusConfirmed,
        LinkStatusValue.rejected => l.linkStatusRejected,
        LinkStatusValue.broken => l.linkStatusBroken,
      },
      LinkStatusUnknown(:final rawValue) => rawValue,
    };

/// What a link is: a transfer between own accounts or, between profiles,
/// its kind.
String linkTitle(AppLocalizations l, Link link) {
  if (link.type == LinkType.transfer) return l.linkTypeTransfer;
  if (link.type == LinkType.acquiring) return l.linkTypeAcquiring;
  final kind = link.kind;
  return kind == null
      ? l.linkTypeInterProfile
      : '${l.linkTypeInterProfile} · ${linkKindLabel(l, kind)}';
}

String linkActionLabel(AppLocalizations l, LinkAction action) =>
    switch (action) {
      LinkAction.confirm => l.linkConfirm,
      LinkAction.reject => l.linkReject,
      LinkAction.breakLink => l.linkBreak,
    };

/// One link: what it is, its legs (outflow first) with their accounts, its
/// status and the actions the status allows.
class LinkTile extends ConsumerWidget {
  const LinkTile({super.key, required this.link});

  final Link link;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    LinkAction action,
  ) async {
    final l = AppLocalizations.of(context);
    if (action == LinkAction.breakLink &&
        !await confirmAction(
          context,
          message: l.linkBreakConfirm,
          action: l.linkBreak,
        )) {
      return;
    }
    try {
      await runLinkAction(ref, link, action);
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        a.id: a.name,
    };
    final legs = [
      for (final leg in link.legs)
        [formatMoney(leg.amount), ?accounts[leg.accountId]].join(' '),
    ].join(' → ');
    final actions = linkActions(link);
    return MergeSemantics(
      child: ListTile(
        key: linkTileKey(link.id),
        leading: Icon(switch (link.type) {
          LinkType.transfer => Icons.swap_horiz_rounded,
          LinkType.acquiring => Icons.qr_code_2_rounded,
          _ => Icons.compare_arrows_rounded,
        }),
        title: Text(linkTitle(l, link)),
        subtitle: Text(
          [legs, linkStatusLabel(l, link.status)].join('\n'),
          style: FynonaTypography.caption.copyWith(color: c.contentSecondary),
        ),
        isThreeLine: true,
        trailing: actions.isEmpty
            ? null
            : PopupMenuButton<LinkAction>(
                key: linkMenuKey(link.id),
                tooltip: l.linkActions,
                onSelected: (action) => _run(context, ref, action),
                itemBuilder: (_) => [
                  for (final action in actions)
                    PopupMenuItem(
                      key: linkActionKey(action),
                      value: action,
                      child: Text(linkActionLabel(l, action)),
                    ),
                ],
              ),
      ),
    );
  }
}

/// One linked operation of a link, e.g. an acquiring payment of a
/// settlement (DOM-51): its amount and account; opens the operation.
class LinkLegTile extends ConsumerWidget {
  const LinkLegTile({super.key, required this.leg});

  final LinkLeg leg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final account = (ref.watch(allAccountsProvider).value ?? const <Account>[])
        .where((a) => a.id == leg.accountId)
        .firstOrNull;
    return Semantics(
      onTapHint: l.linkLegOpen,
      child: ListTile(
        key: linkLegKey(leg.operationId),
        leading: const Icon(Icons.subdirectory_arrow_right_rounded),
        title: Text(
          formatMoney(leg.amount),
          style: FynonaTypography.rowTitle.copyWith(
            color: amountColor(context.fynonaColors, leg.amount),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        subtitle: account == null ? null : Text(account.name),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.go(operationPath(leg.operationId)),
      ),
    );
  }
}

/// The first operations of a profile, newest first, to link with.
final _profileOperationsProvider = FutureProvider.autoDispose
    .family<List<Transaction>, String>((ref, profileId) async {
      final page = await ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.transactions.listTransactions(
              profileId: profileId,
              limit: operationsPageSize,
            ),
          );
      return page.items;
    }, retry: noRetry);

/// Links [operation] with an operation of another profile (DOM-42): the user
/// picks the profile, the opposite operation in the same currency and the
/// kind; the server checks the amounts. The key of a request is kept while
/// the user sends the same request again (API-20).
Future<Link?> showInterProfileLinkDialog(
  BuildContext context,
  Transaction operation,
) => showDialog<Link>(
  context: context,
  builder: (_) => _InterProfileLinkDialog(operation: operation),
);

class _InterProfileLinkDialog extends ConsumerStatefulWidget {
  const _InterProfileLinkDialog({required this.operation});

  final Transaction operation;

  @override
  ConsumerState<_InterProfileLinkDialog> createState() =>
      _InterProfileLinkDialogState();
}

class _InterProfileLinkDialogState
    extends ConsumerState<_InterProfileLinkDialog>
    with AuthFormState {
  String? _profileId;
  String? _otherId;
  LinkKind? _kind;
  String? _sentBody;
  String _key = newIdempotencyKey();

  Transaction get _operation => widget.operation;

  bool get _outflow => '${_operation.amount.amount}'.startsWith('-');

  /// Operations that can be the other leg: income or expense of the other
  /// direction in the same currency.
  bool _fits(Transaction t) =>
      categoryKindOf(t.kind) != null &&
      t.amount.currency == _operation.amount.currency &&
      '${t.amount.amount}'.startsWith('-') != _outflow;

  String _keyFor(LinkCreate body) {
    final encoded = jsonEncode(body.toJson());
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    return _key;
  }

  Future<void> _save() => submit(() async {
    final body = LinkCreate(
      operationIds: [_operation.id, _otherId!],
      kind: _kind,
    );
    final key = _keyFor(body);
    final link = await ref
        .read(apiTransportProvider)
        .call((api) => api.links.createLink(idempotencyKey: key, body: body));
    refreshLinked(ref, body.operationIds);
    if (mounted) Navigator.pop(context, link);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profiles = [
      for (final p
          in ref.watch(financeProfilesProvider).value ??
              const <FinanceProfile>[])
        if (!p.archived && p.id != _operation.profileId) p,
    ];
    final profileId = _profileId;
    final candidates = profileId == null
        ? null
        : ref.watch(_profileOperationsProvider(profileId));
    final others = [
      for (final t in candidates?.value ?? const <Transaction>[])
        if (_fits(t)) t,
    ];
    final error = this.error;
    return AlertDialog(
      title: Text(l.linkCreateTitle),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                [
                  formatMoney(_operation.amount),
                  formatDay(context, _operation.localDate),
                ].join(' · '),
              ),
              DropdownButtonFormField<String>(
                key: linkProfileFieldKey,
                initialValue: profileId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.linkProfile),
                items: [
                  for (final p in profiles)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: (v) => setState(() {
                  _profileId = v;
                  _otherId = null;
                }),
                validator: (v) => v == null ? l.linkProfileRequired : null,
              ),
              if (candidates != null && candidates.isLoading)
                const LinearProgressIndicator()
              else if (candidates?.error case final e?)
                AuthMessage(problemText(l, e), error: true),
              DropdownButtonFormField<String>(
                key: linkOperationFieldKey,
                initialValue: _otherId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.linkOperation),
                items: [
                  for (final t in others)
                    DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        [
                          formatMoney(t.amount),
                          formatDay(context, t.localDate),
                          if (t.counterparty.isNotEmpty)
                            t.counterparty
                          else if (t.description.isNotEmpty)
                            t.description,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _otherId = v),
                validator: (v) => v == null ? l.linkOperationRequired : null,
              ),
              DropdownButtonFormField<LinkKind>(
                key: linkKindFieldKey,
                initialValue: _kind,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.linkKind),
                items: [
                  for (final k in linkKinds)
                    DropdownMenuItem(
                      value: k,
                      child: Text(linkKindLabel(l, k)),
                    ),
                ],
                onChanged: (v) => setState(() => _kind = v),
                validator: (v) => v == null ? l.linkKindRequired : null,
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: FynonaTokens.space8,
                  ),
                  child: AuthMessage(problemText(l, error), error: true),
                ),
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
          key: linkSubmitKey,
          onPressed: busy ? null : _save,
          child: Text(l.linkCreate),
        ),
      ],
    );
  }
}
