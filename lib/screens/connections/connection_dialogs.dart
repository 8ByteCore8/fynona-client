import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/connections.dart';
import '../../finance/finance.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
import '../profiles/profile_labels.dart';

const connectTokenFieldKey = ValueKey('connect-token');
const connectRequestIdFieldKey = ValueKey('connect-request-id');
const connectAddressFieldKey = ValueKey('connect-address');
const connectSubmitKey = ValueKey('connect-submit');
const assignSubmitKey = ValueKey('assign-submit');
const deleteKeepKey = ValueKey('connection-delete-keep');
const deleteAllKey = ValueKey('connection-delete-all');
const deleteConfirmKey = ValueKey('connection-delete-confirm');
const reauthConnectNewKey = ValueKey('reauth-connect-new');

/// The refusal of credentials that belong to another provider customer
/// than the connection's (INT-14).
const credentialsMismatchCode = 'connection.credentials_mismatch';

ValueKey<String> connectorTileKey(String id) => ValueKey('connector-$id');
ValueKey<String> assignFieldKey(String id) => ValueKey('assign-$id');

/// The value of «leave out» in an assignment field.
const _ignore = '';

/// Picks a connector from the catalog (INT-1); null when cancelled.
Future<ConnectorManifest?> showConnectorPicker(BuildContext context) =>
    showModalBottomSheet<ConnectorManifest>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _ConnectorPicker(),
    );

class _ConnectorPicker extends ConsumerWidget {
  const _ConnectorPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(connectorsProvider);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: FynonaTokens.spaceContentInset,
                vertical: FynonaTokens.space8,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l.connectionsCatalogTitle,
                  style: FynonaTypography.sectionTitle.copyWith(
                    color: context.fynonaColors.contentPrimary,
                  ),
                ),
              ),
            ),
            switch (catalog) {
              AsyncData(:final value) when value.isEmpty => Padding(
                padding: const EdgeInsetsDirectional.all(FynonaTokens.space16),
                child: Text(l.connectionsCatalogEmpty),
              ),
              AsyncData(:final value) => Column(
                children: [
                  for (final c in value)
                    ListTile(
                      key: connectorTileKey(c.id),
                      leading: const Icon(Icons.account_balance_rounded),
                      title: Text(c.name),
                      onTap: () => Navigator.pop(context, c),
                    ),
                ],
              ),
              AsyncError(:final error) => Padding(
                padding: const EdgeInsetsDirectional.all(FynonaTokens.space16),
                child: Row(
                  children: [
                    Expanded(
                      child: AuthMessage(problemText(l, error), error: true),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(connectorsProvider),
                      child: Text(l.commonRetry),
                    ),
                  ],
                ),
              ),
              _ => const Padding(
                padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}

/// The connect form of [connector], driven by its credential kind (INT-2):
/// a token, a token with a request id, or a public address. The secret is
/// obscured, lives only in the field and is cleared after every submit; a
/// `402 entitlement.exceeded` stays in the form while the app shows the plan
/// offer (MON-4). Returns the new connection.
Future<Connection?> showConnectDialog(
  BuildContext context,
  ConnectorManifest connector,
) async {
  final result = await showDialog<_ConnectResult>(
    context: context,
    builder: (_) => _ConnectDialog(connector: connector),
  );
  return result?.connection;
}

/// What «Ввести дані знову» ended with: the same connection with new
/// credentials, or the user's choice to connect the other customer's
/// credentials as a new connection.
typedef ReauthResult = ({Connection? updated, bool connectNew});

/// The same form for new credentials of connection [connectionId]
/// (`PUT /v1/connections/{id}/credentials`, INT-14): the connection keeps
/// its id, accounts and history. Credentials of another provider customer
/// (`422 connection.credentials_mismatch`) show the server's text and offer
/// a new connection instead.
Future<ReauthResult?> showReauthDialog(
  BuildContext context,
  ConnectorManifest connector,
  String connectionId,
) async {
  final result = await showDialog<_ConnectResult>(
    context: context,
    builder: (_) =>
        _ConnectDialog(connector: connector, connectionId: connectionId),
  );
  if (result == null) return null;
  return (updated: result.connection, connectNew: result.connectNew);
}

typedef _ConnectResult = ({Connection? connection, bool connectNew});

class _ConnectDialog extends ConsumerStatefulWidget {
  const _ConnectDialog({required this.connector, this.connectionId});

  final ConnectorManifest connector;

  /// The connection that gets new credentials; null connects a new one.
  final String? connectionId;

  @override
  ConsumerState<_ConnectDialog> createState() => _ConnectDialogState();
}

class _ConnectDialogState extends ConsumerState<_ConnectDialog>
    with AuthFormState {
  final _token = TextEditingController();
  final _requestId = TextEditingController();
  final _address = TextEditingController();

  ConnectorManifestCredentialKind get _kind => widget.connector.credentialKind;

  @override
  void dispose() {
    _token.dispose();
    _requestId.dispose();
    _address.dispose();
    super.dispose();
  }

  ConnectionCredentials _credentials() => switch (_kind) {
    ConnectorManifestCredentialKind.tokenRequestId => ConnectionCredentials(
      token: _token.text,
      requestId: _requestId.text.trim(),
    ),
    ConnectorManifestCredentialKind.publicAddress => ConnectionCredentials(
      address: _address.text.trim(),
    ),
    _ => ConnectionCredentials(token: _token.text),
  };

  Future<void> _connect() => submit(() async {
    final credentials = _credentials();
    _token.clear();
    final transport = ref.read(apiTransportProvider);
    final id = widget.connectionId;
    final connection = await transport.call(
      (api) => id == null
          ? api.connections.createConnection(
              idempotencyKey: newIdempotencyKey(),
              body: ConnectionCreate(
                connector: widget.connector.id,
                credentials: credentials,
              ),
            )
          : api.connections.updateConnectionCredentials(
              id: id,
              idempotencyKey: newIdempotencyKey(),
              body: ConnectionCredentialsUpdate(credentials: credentials),
            ),
    );
    if (mounted) {
      Navigator.pop<_ConnectResult>(context, (
        connection: connection,
        connectNew: false,
      ));
    }
  });

  bool get _mismatch => switch (error) {
    ApiProblemException(code: credentialsMismatchCode) => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    String? required(String? v) =>
        (v?.trim() ?? '').isEmpty ? l.connectFieldRequired : null;
    Widget token() => TextFormField(
      key: connectTokenFieldKey,
      controller: _token,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      decoration: InputDecoration(labelText: l.connectToken),
      validator: required,
    );
    final (hint, fields) = switch (_kind) {
      ConnectorManifestCredentialKind.token => (l.connectHintToken, [token()]),
      ConnectorManifestCredentialKind.tokenRequestId => (
        l.connectHintTokenRequestId,
        [
          token(),
          TextFormField(
            key: connectRequestIdFieldKey,
            controller: _requestId,
            autocorrect: false,
            decoration: InputDecoration(labelText: l.connectRequestId),
            validator: required,
          ),
        ],
      ),
      ConnectorManifestCredentialKind.publicAddress => (
        l.connectHintAddress,
        [
          TextFormField(
            key: connectAddressFieldKey,
            controller: _address,
            autocorrect: false,
            decoration: InputDecoration(labelText: l.connectAddress),
            validator: required,
          ),
        ],
      ),
      _ => (l.connectKindUnsupported, <Widget>[]),
    };
    return AlertDialog(
      title: Text(l.connectTitle(widget.connector.name)),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(hint),
              ...fields,
              if (error != null)
                AuthMessage(problemText(l, error), error: true),
              if (_mismatch) Text(l.reauthMismatchHint),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        if (_mismatch)
          TextButton(
            key: reauthConnectNewKey,
            onPressed: busy
                ? null
                : () => Navigator.pop<_ConnectResult>(context, (
                    connection: null,
                    connectNew: true,
                  )),
            child: Text(l.reauthConnectNew),
          ),
        FilledButton(
          key: connectSubmitKey,
          onPressed: busy || fields.isEmpty ? null : _connect,
          child: Text(l.connectSubmit),
        ),
      ],
    );
  }
}

/// Assigns each discovered account of connection [id] to a profile or
/// leaves it out (DOM-21); true once saved.
Future<bool?> showAssignDialog(BuildContext context, String id) =>
    showDialog<bool>(
      context: context,
      builder: (_) => _AssignDialog(id: id),
    );

class _AssignDialog extends ConsumerStatefulWidget {
  const _AssignDialog({required this.id});

  final String id;

  @override
  ConsumerState<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends ConsumerState<_AssignDialog>
    with AuthFormState {
  /// The chosen profile id per discovered account; [_ignore] leaves it out.
  final _choices = <String, String>{};

  String _initial(ConnectionAccount a, List<FinanceProfile> profiles) =>
      switch (a.state) {
        ConnectionAccountState.assigned => a.profileId ?? _ignore,
        ConnectionAccountState.ignored => _ignore,
        _ =>
          ref.read(selectedProfileProvider) ?? profiles.firstOrNull?.id ?? '',
      };

  Future<void> _save(
    List<ConnectionAccount> accounts,
    List<FinanceProfile> profiles,
  ) => submit(() async {
    final items = [
      for (final a in accounts)
        if (_choices[a.id] ?? _initial(a, profiles) case final choice
            when a.state == ConnectionAccountState.new2 ||
                choice != _initial(a, profiles))
          choice == _ignore
              ? ConnectionAccountsAssignAccountsItem(
                  accountId: a.id,
                  action: ConnectionAccountsAssignAccountsItemAction.ignore,
                )
              : ConnectionAccountsAssignAccountsItem(
                  accountId: a.id,
                  action: ConnectionAccountsAssignAccountsItemAction.assign,
                  profileId: choice,
                ),
    ];
    if (items.isNotEmpty) {
      await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.connections.assignConnectionAccounts(
              id: widget.id,
              idempotencyKey: newIdempotencyKey(),
              body: ConnectionAccountsAssign(accounts: items),
            ),
          );
    }
    if (mounted) Navigator.pop(context, true);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    final accounts = ref.watch(connectionAccountsProvider(widget.id));
    final profiles = ref
        .watch(financeProfilesProvider)
        .value
        ?.where((p) => !p.archived);
    final ready = accounts.value != null && profiles != null;
    return AlertDialog(
      title: Text(l.assignTitle),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              switch (accounts) {
                AsyncData(:final value) when value.isEmpty => Text(
                  l.assignNone,
                ),
                AsyncData(:final value) when profiles != null => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.assignHint),
                    for (final a in value)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: FynonaTokens.space16,
                        ),
                        child: DropdownButtonFormField<String>(
                          key: assignFieldKey(a.id),
                          initialValue: _initial(a, profiles.toList()),
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l.assignProfileFor(a.name),
                            helperText: [a.currency, ?a.iban].join(' · '),
                          ),
                          items: [
                            for (final p in profiles)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            DropdownMenuItem(
                              value: _ignore,
                              child: Text(l.assignIgnore),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _choices[a.id] = v ?? _ignore),
                        ),
                      ),
                  ],
                ),
                AsyncError(:final error) => AuthMessage(
                  problemText(l, error),
                  error: true,
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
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
          key: assignSubmitKey,
          onPressed: busy || !ready
              ? null
              : () => _save(accounts.value!, profiles.toList()),
          child: Text(l.commonSave),
        ),
      ],
    );
  }
}

/// Asks to delete a connection named [name] and what to do with its loaded
/// operations (DOM-23): keep them archived (the default) or delete them
/// together. Returns `delete_data`, or null when cancelled.
Future<bool?> showDeleteConnectionDialog(BuildContext context, String name) =>
    showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(name: name),
    );

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog({required this.name});

  final String name;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _deleteData = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget option(Key key, bool value, String title, String hint) => Semantics(
      inMutuallyExclusiveGroup: true,
      checked: _deleteData == value,
      child: ListTile(
        key: key,
        contentPadding: EdgeInsetsDirectional.zero,
        leading: Icon(
          _deleteData == value
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
        ),
        title: Text(title),
        subtitle: Text(hint),
        selected: _deleteData == value,
        onTap: () => setState(() => _deleteData = value),
      ),
    );
    return AlertDialog(
      title: Text(l.connectionDeleteTitle(widget.name)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.connectionDeleteQuestion),
            option(
              deleteKeepKey,
              false,
              l.connectionDeleteKeep,
              l.connectionDeleteKeepHint,
            ),
            option(
              deleteAllKey,
              true,
              l.connectionDeleteAll,
              l.connectionDeleteAllHint,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          key: deleteConfirmKey,
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.pop(context, _deleteData),
          child: Text(l.commonDelete),
        ),
      ],
    );
  }
}
