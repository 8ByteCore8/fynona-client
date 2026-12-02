import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/operations.dart';
import '../../finance/overview.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import 'profile_dialogs.dart';
import 'profile_labels.dart';

const profileCreateKey = ValueKey('profile-create');
const profilesMasterKey = ValueKey('profiles-master');
const profileDetailKey = ValueKey('profile-detail');
const profileRenameKey = ValueKey('profile-rename');
const profileArchiveKey = ValueKey('profile-archive');
const profileDeleteKey = ValueKey('profile-delete');
const regimeChangeKey = ValueKey('regime-change');
const accountCreateKey = ValueKey('money-account-create');
const accountRenameKey = ValueKey('money-account-rename');
const accountArchiveKey = ValueKey('money-account-archive');
const accountDeleteKey = ValueKey('money-account-delete');
const accountCurrenciesKey = ValueKey('money-account-currencies');
const accountExchangeKey = ValueKey('money-account-exchange');

ValueKey<String> profileTileKey(String id) => ValueKey('profile-tile-$id');
ValueKey<String> regimeTileKey(String id) => ValueKey('regime-tile-$id');
ValueKey<String> accountTileKey(String id) => ValueKey('money-account-$id');
ValueKey<String> accountMenuKey(String id) =>
    ValueKey('money-account-menu-$id');
ValueKey<String> balanceKey(String id) => ValueKey('money-account-balance-$id');

/// One commodity's balance of a multi-currency or connected account.
ValueKey<String> balanceLineKey(String id, String commodity) =>
    ValueKey('money-account-balance-$id-$commodity');

/// What the provider reported for one commodity of a connected account and
/// the difference to the ledger.
ValueKey<String> reportedKey(String id, String commodity) =>
    ValueKey('money-account-reported-$id-$commodity');

/// The part of a connected account's balance in one commodity that
/// provisional trades posted (IBKR trade confirmations).
ValueKey<String> provisionalBalanceKey(String id, String commodity) =>
    ValueKey('money-account-provisional-$id-$commodity');

/// Ще → Профілі (CLI-12): every profile, archived ones marked, and creation.
/// On compact windows a profile opens on its own screen; wider windows show
/// the list and the chosen profile side by side (CLI-13).
class ProfilesScreen extends ConsumerStatefulWidget {
  const ProfilesScreen({super.key});

  @override
  ConsumerState<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends ConsumerState<ProfilesScreen> {
  /// The profile in the detail pane of a wide window.
  String? _selected;

  Future<void> _create(bool wide) async {
    final profile = await showCreateProfileDialog(context);
    if (profile == null || !mounted) return;
    ref.invalidate(financeProfilesProvider);
    _open(profile.id, wide);
  }

  void _open(String id, bool wide) {
    if (wide) {
      setState(() => _selected = id);
    } else {
      context.go(profilePath(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final sizeClass = WindowSizeClass.of(MediaQuery.sizeOf(context).width);
    final wide = !sizeClass.usesBottomBar;
    final list = _ProfileList(
      selected: wide ? _selected : null,
      onOpen: (id) => _open(id, wide),
      onCreate: () => _create(wide),
    );
    final selected = _selected;
    return Scaffold(
      backgroundColor: colors.backgroundBase,
      appBar: AppBar(
        backgroundColor: colors.backgroundBase,
        title: Semantics(header: true, child: Text(l.moreProfiles)),
      ),
      body: !wide
          ? list
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  key: profilesMasterKey,
                  width: sizeClass == WindowSizeClass.medium
                      ? FynonaTokens.sizeMasterPaneMedium
                      : FynonaTokens.sizeMasterPane,
                  child: list,
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selected == null
                      ? Center(
                          child: Text(
                            l.profilesSelectHint,
                            style: FynonaTypography.body.copyWith(
                              color: colors.contentSecondary,
                            ),
                          ),
                        )
                      : ListView(
                          key: profileDetailKey,
                          padding: const EdgeInsetsDirectional.only(
                            bottom: FynonaTokens.space24,
                          ),
                          children: [
                            ProfileDetails(
                              key: ValueKey(selected),
                              id: selected,
                              onDeleted: () => setState(() => _selected = null),
                            ),
                          ],
                        ),
                ),
              ],
            ),
    );
  }
}

class _ProfileList extends ConsumerWidget {
  const _ProfileList({
    required this.selected,
    required this.onOpen,
    required this.onCreate,
  });

  final String? selected;
  final ValueChanged<String> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    return ListView(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.paddingOf(context).bottom + FynonaTokens.space24,
      ),
      children: [
        ListTile(
          key: profileCreateKey,
          leading: const Icon(Icons.add_rounded),
          title: Text(l.profileCreate),
          onTap: onCreate,
        ),
        AsyncSection(
          provider: financeProfilesProvider,
          data: (profiles) => profiles.isEmpty
              ? SectionBody(child: Text(l.profilesEmpty))
              : Column(
                  children: [
                    for (final (i, p) in profiles.indexed)
                      ListTile(
                        key: profileTileKey(p.id),
                        leading: Icon(
                          templateIcon(p.template),
                          color: p.archived
                              ? colors.contentSecondary
                              : profileColor(colors, i),
                        ),
                        title: Text(p.name),
                        subtitle: Text(
                          [
                            l.profileSummary(
                              templateLabel(l, p.template),
                              p.baseCurrency,
                            ),
                            if (p.archived) l.commonArchived,
                          ].join(' · '),
                        ),
                        selected: p.id == selected,
                        onTap: () => onOpen(p.id),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// One profile on its own screen (compact windows).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final name = ref.watch(financeProfileProvider(id)).value?.value.name;
    return SettingsPage(
      title: name ?? l.moreProfiles,
      children: [
        ProfileDetails(id: id, onDeleted: () => context.go(profilesPath)),
      ],
    );
  }
}

/// A profile: rename, archive and unarchive, delete (DOM-6), its regime
/// history for `fop` and `tov` (DOM-3) and its money accounts (DOM-20).
class ProfileDetails extends ConsumerWidget {
  const ProfileDetails({super.key, required this.id, required this.onDeleted});

  final String id;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(financeProfileProvider(id));
    final l = AppLocalizations.of(context);
    return switch (value) {
      AsyncData(:final value) => _Details(profile: value, onDeleted: onDeleted),
      AsyncError(:final error) => SectionBody(
        child: Row(
          children: [
            Expanded(child: AuthMessage(problemText(l, error), error: true)),
            TextButton(
              onPressed: () => ref.invalidate(financeProfileProvider(id)),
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
  const _Details({required this.profile, required this.onDeleted});

  final Versioned<FinanceProfile> profile;
  final VoidCallback onDeleted;

  FinanceProfile get _p => profile.value;

  void _refresh(WidgetRef ref) {
    ref.invalidate(financeProfilesProvider);
    ref.invalidate(financeProfileProvider(_p.id));
  }

  /// Patches the profile against its current version, read on every attempt,
  /// so a repeat after a `412` goes against the new version.
  Future<void> _update(WidgetRef ref, FinanceProfileUpdate update) async {
    final transport = ref.read(apiTransportProvider);
    try {
      final current = await transport.getFinanceProfile(_p.id);
      await transport.updateFinanceProfile(_p.id, update, etag: current.etag);
    } finally {
      _refresh(ref);
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return showFormDialog<bool>(
      context,
      title: l.commonRename,
      fields: [
        DialogField(
          key: profileNameFieldKey,
          label: l.commonName,
          initialValue: _p.name,
          validator: (v) => v.isEmpty ? l.commonNameRequired : null,
        ),
      ],
      action: l.commonSave,
      errorText: problemText,
      run: (values) async {
        await _update(ref, FinanceProfileUpdate(name: values.single));
        return true;
      },
    );
  }

  Future<void> _toggleArchive(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    try {
      await _update(ref, FinanceProfileUpdate(archived: !_p.archived));
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final confirmed = await confirmAction(
      context,
      message: l.profileDeleteConfirm(_p.name),
      action: l.commonDelete,
    );
    if (!confirmed) return;
    try {
      await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.profiles.deleteProfile(
              id: _p.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
      return;
    }
    if (ref.read(selectedProfileProvider) == _p.id) {
      ref.read(selectedProfileProvider.notifier).select(null);
    }
    ref.invalidate(financeProfilesProvider);
    onDeleted();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final hasRegimes = regimesOf(_p.template).isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(templateIcon(_p.template)),
          title: Semantics(
            header: true,
            child: Text(
              _p.name,
              style: FynonaTypography.sectionTitle.copyWith(
                color: colors.contentPrimary,
              ),
            ),
          ),
          subtitle: Text(
            [
              l.profileSummary(templateLabel(l, _p.template), _p.baseCurrency),
              if (_p.archived) l.commonArchived,
            ].join(' · '),
          ),
        ),
        SectionBody(
          child: Wrap(
            spacing: FynonaTokens.space8,
            runSpacing: FynonaTokens.space8,
            children: [
              OutlinedButton.icon(
                key: profileRenameKey,
                icon: const Icon(Icons.edit_rounded),
                label: Text(l.commonRename),
                onPressed: () => _rename(context, ref),
              ),
              OutlinedButton.icon(
                key: profileArchiveKey,
                icon: Icon(
                  _p.archived ? Icons.unarchive_rounded : Icons.archive_rounded,
                ),
                label: Text(_p.archived ? l.commonUnarchive : l.commonArchive),
                onPressed: () => _toggleArchive(context, ref),
              ),
              OutlinedButton.icon(
                key: profileDeleteKey,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l.commonDelete),
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
        ),
        if (hasRegimes) ...[
          SectionTitle(l.regimesTitle),
          _Regimes(profile: _p),
        ],
        SectionTitle(l.accountsTitle),
        _Accounts(profile: _p),
      ],
    );
  }
}

class _Regimes extends ConsumerWidget {
  const _Regimes({required this.profile});

  final FinanceProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = regimesProvider(profile.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection(
          provider: provider,
          data: (regimes) => regimes.isEmpty
              ? SectionBody(child: Text(l.regimesEmpty))
              : Column(
                  children: [
                    for (final r in regimes)
                      ListTile(
                        key: regimeTileKey(r.id),
                        title: Text(regimeLabel(l, r.regime)),
                        subtitle: Text(
                          [
                            switch (r.effectiveTo) {
                              null => l.regimeOpen(
                                formatDay(context, r.effectiveFrom),
                              ),
                              final to => l.regimeInterval(
                                formatDay(context, r.effectiveFrom),
                                formatDay(context, to),
                              ),
                            },
                            r.vatPayer ? l.regimeVatYes : l.regimeVatNo,
                          ].join(' · '),
                        ),
                      ),
                  ],
                ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: FynonaTokens.space8,
            ),
            child: TextButton.icon(
              key: regimeChangeKey,
              icon: const Icon(Icons.event_repeat_rounded),
              label: Text(l.regimeChange),
              onPressed: () async {
                final list = await showRegimeDialog(context, profile: profile);
                if (list != null) ref.invalidate(provider);
              },
            ),
          ),
        ),
      ],
    );
  }
}

enum _AccountAction { rename, currencies, exchange, archive, delete }

class _Accounts extends ConsumerWidget {
  const _Accounts({required this.profile});

  final FinanceProfile profile;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    Account account,
    _AccountAction action,
  ) async {
    final l = AppLocalizations.of(context);
    final transport = ref.read(apiTransportProvider);
    void refresh() {
      ref.invalidate(accountsProvider(profile.id));
      ref.invalidate(balancesProvider(account.id));
    }

    try {
      switch (action) {
        case _AccountAction.rename:
          final current = await transport.getMoneyAccount(account.id);
          if (!context.mounted) return;
          await showFormDialog<bool>(
            context,
            title: l.commonRename,
            fields: [
              DialogField(
                key: accountNameFieldKey,
                label: l.commonName,
                initialValue: current.value.name,
                validator: (v) => v.isEmpty ? l.commonNameRequired : null,
              ),
            ],
            action: l.commonSave,
            errorText: problemText,
            run: (values) async {
              final latest = await transport.getMoneyAccount(account.id);
              await transport.updateMoneyAccount(
                account.id,
                AccountUpdate(name: values.single),
                etag: latest.etag,
              );
              return true;
            },
          );
        case _AccountAction.currencies:
          final current = await transport.getMoneyAccount(account.id);
          if (!context.mounted) return;
          await showCommoditiesDialog(context, account: current.value);
        case _AccountAction.exchange:
          final booked = await showExchangeDialog(context, account: account);
          if (booked != null) {
            ref.read(operationsProvider.notifier).reload();
            refreshOverview(ref);
          }
        case _AccountAction.archive:
          final current = await transport.getMoneyAccount(account.id);
          await transport.updateMoneyAccount(
            account.id,
            AccountUpdate(archived: !current.value.archived),
            etag: current.etag,
          );
        case _AccountAction.delete:
          final confirmed = await confirmAction(
            context,
            message: l.moneyAccountDeleteConfirm(account.name),
            action: l.commonDelete,
          );
          if (!confirmed) return;
          await transport.call(
            (api) => api.accounts.removeAccount(
              id: account.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
      }
    } on Object catch (e) {
      if (context.mounted) showNotice(context, problemText(l, e));
    } finally {
      refresh();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final provider = accountsProvider(profile.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection(
          provider: provider,
          data: (accounts) => accounts.isEmpty
              ? SectionBody(child: Text(l.accountsEmpty))
              : Column(
                  children: [
                    for (final a in accounts)
                      ListTile(
                        key: accountTileKey(a.id),
                        leading: Icon(
                          kindIcon(a.kind),
                          color: a.archived ? colors.contentSecondary : null,
                        ),
                        title: Text(a.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                kindLabel(l, a.kind),
                                if (a.source == AccountSource.connection)
                                  l.connectionMark,
                                if (a.archived) l.commonArchived,
                              ].join(' · '),
                            ),
                            _Balance(account: a),
                          ],
                        ),
                        trailing: PopupMenuButton<_AccountAction>(
                          key: accountMenuKey(a.id),
                          tooltip: l.commonActions(a.name),
                          onSelected: (action) => _act(context, ref, a, action),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              key: accountRenameKey,
                              value: _AccountAction.rename,
                              child: Text(l.commonRename),
                            ),
                            if (a.source == AccountSource.manual)
                              PopupMenuItem(
                                key: accountCurrenciesKey,
                                value: _AccountAction.currencies,
                                child: Text(l.moneyAccountCurrencies),
                              ),
                            if (a.source == AccountSource.manual &&
                                !a.archived &&
                                a.commodities.length > 1)
                              PopupMenuItem(
                                key: accountExchangeKey,
                                value: _AccountAction.exchange,
                                child: Text(l.moneyAccountExchange),
                              ),
                            PopupMenuItem(
                              key: accountArchiveKey,
                              value: _AccountAction.archive,
                              child: Text(
                                a.archived
                                    ? l.commonUnarchive
                                    : l.commonArchive,
                              ),
                            ),
                            PopupMenuItem(
                              key: accountDeleteKey,
                              value: _AccountAction.delete,
                              child: Text(l.commonDelete),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: FynonaTokens.space8,
            ),
            child: TextButton.icon(
              key: accountCreateKey,
              icon: const Icon(Icons.add_rounded),
              label: Text(l.moneyAccountCreate),
              onPressed: () async {
                final account = await showCreateAccountDialog(
                  context,
                  profile: profile,
                );
                if (account != null) ref.invalidate(provider);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The balance of an account per commodity, the primary currency first,
/// exactly as the server formats it (CLI-1); nothing while it loads or
/// cannot be read. A single balance reads as one line, as before; several
/// get one line and one screen-reader label each, and a connected account
/// adds under each what its provider reported and the difference (DOM-17).
class _Balance extends ConsumerWidget {
  const _Balance({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = account.id;
    final balances = ref.watch(balancesProvider(id)).value;
    if (balances == null) return const SizedBox.shrink();
    final style = FynonaTypography.body.copyWith(
      color: context.fynonaColors.contentPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final connected = account.source == AccountSource.connection;
    final reported = {
      if (connected)
        for (final b in account.balances)
          if (b.reported case final r?)
            b.commodity: l.moneyAccountReported(
              '$r ${b.commodity}',
              '${balanceDifference(b.amount, r, b.provisional)} ${b.commodity}',
            ),
    };
    final provisional = {
      if (connected)
        for (final b in account.balances)
          if (b.provisional case final p?)
            b.commodity: l.moneyAccountProvisional('$p ${b.commodity}'),
    };
    if (balances.length <= 1 && reported.isEmpty && provisional.isEmpty) {
      final text = balances.map(formatMoney).join('\n');
      return Semantics(
        label: l.moneyAccountBalanceLabel(text),
        excludeSemantics: true,
        child: Text(text, key: balanceKey(id), style: style),
      );
    }
    return Column(
      key: balanceKey(id),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final money in balances) ...[
          Semantics(
            label: l.moneyAccountBalanceLabel(formatMoney(money)),
            excludeSemantics: true,
            child: Text(
              formatMoney(money),
              key: balanceLineKey(id, money.currency),
              style: style,
            ),
          ),
          if (reported[money.currency] case final text?)
            Text(
              text,
              key: reportedKey(id, money.currency),
              style: FynonaTypography.body.copyWith(
                color: context.fynonaColors.contentSecondary,
              ),
            ),
          if (provisional[money.currency] case final text?)
            Text(
              text,
              key: provisionalBalanceKey(id, money.currency),
              style: FynonaTypography.body.copyWith(
                color: context.fynonaColors.contentSecondary,
              ),
            ),
        ],
      ],
    );
  }
}
