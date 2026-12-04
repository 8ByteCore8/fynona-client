import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/wallet_discovery.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../profiles/profile_labels.dart';

const discoveredSectionKey = ValueKey('discovered-assets');
const discoveredEmptyKey = ValueKey('discovered-empty');
const discoveredErrorKey = ValueKey('discovered-error');
const ignoredAssetsKey = ValueKey('ignored-assets');

ValueKey<String> discoveredAssetKey(String id) => ValueKey('discovered-$id');
ValueKey<String> trackAssetKey(String id) => ValueKey('track-$id');
ValueKey<String> ignoreAssetKey(String id) => ValueKey('ignore-$id');
ValueKey<String> restoreAssetKey(String id) => ValueKey('restore-$id');

/// «Знайдено» of a connected wallet (INT-6): the tokens a sync found, each
/// with its symbol, chain and the balance the server read, to track or to
/// ignore; the ignored ones in a collapsed list, each to return.
class DiscoveredAssets extends ConsumerStatefulWidget {
  const DiscoveredAssets({super.key, required this.account});

  /// The wallet money account.
  final String account;

  @override
  ConsumerState<DiscoveredAssets> createState() => _DiscoveredAssetsState();
}

class _DiscoveredAssetsState extends ConsumerState<DiscoveredAssets> {
  /// The asset whose decision is on its way.
  String? _busy;
  Object? _error;

  Future<void> _decide(
    DiscoveredAsset asset,
    DiscoveredAssetUpdateState state,
  ) async {
    setState(() {
      _busy = asset.id;
      _error = null;
    });
    try {
      await decideDiscoveredAsset(
        ref,
        account: widget.account,
        asset: asset.id,
        state: state,
      );
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final found = ref.watch(discoveredAssetsProvider(widget.account));
    final ignored =
        ref.watch(ignoredAssetsProvider(widget.account)).value ??
        const <DiscoveredAsset>[];
    final error = _error;
    return Column(
      key: discoveredSectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.discoveredTitle),
        SectionBody(child: Text(l.discoveredHint, style: caption)),
        if (error != null)
          SectionBody(
            key: discoveredErrorKey,
            child: AuthMessage(problemText(l, error), error: true),
          ),
        ...switch (found) {
          AsyncData(:final value) when value.isEmpty => [
            SectionBody(
              key: discoveredEmptyKey,
              child: Text(l.discoveredEmpty, style: caption),
            ),
          ],
          AsyncData(:final value) => [
            for (final a in value)
              _AssetTile(
                asset: a,
                busy: _busy != null,
                actions: [
                  _Action(
                    key: ignoreAssetKey(a.id),
                    label: l.discoveredIgnore,
                    semantics: l.discoveredIgnoreLabel(a.symbol),
                    onPressed: () =>
                        _decide(a, DiscoveredAssetUpdateState.ignored),
                  ),
                  _Action(
                    key: trackAssetKey(a.id),
                    label: l.discoveredTrack,
                    semantics: l.discoveredTrackLabel(a.symbol),
                    primary: true,
                    onPressed: () =>
                        _decide(a, DiscoveredAssetUpdateState.confirmed),
                  ),
                ],
              ),
          ],
          AsyncError(:final error) => [
            SectionBody(
              child: Row(
                children: [
                  Expanded(
                    child: AuthMessage(problemText(l, error), error: true),
                  ),
                  TextButton(
                    onPressed: () => refreshDiscoveredAssets(ref),
                    child: Text(l.commonRetry),
                  ),
                ],
              ),
            ),
          ],
          _ => [const LinearProgressIndicator()],
        },
        if (ignored.isNotEmpty)
          ExpansionTile(
            key: ignoredAssetsKey,
            title: Text(l.discoveredIgnored(ignored.length)),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final a in ignored)
                _AssetTile(
                  asset: a,
                  busy: _busy != null,
                  actions: [
                    _Action(
                      key: restoreAssetKey(a.id),
                      label: l.discoveredRestore,
                      semantics: l.discoveredRestoreLabel(a.symbol),
                      onPressed: () =>
                          _decide(a, DiscoveredAssetUpdateState.discovered),
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// One token: symbol and name, chain and balance, with its actions below
/// (they wrap onto lines of their own when the window is narrow).
class _AssetTile extends StatelessWidget {
  const _AssetTile({
    required this.asset,
    required this.busy,
    required this.actions,
  });

  final DiscoveredAsset asset;
  final bool busy;
  final List<_Action> actions;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final a = asset;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    return Column(
      key: discoveredAssetKey(a.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: ListTile(
            leading: const Icon(Icons.token_outlined),
            title: Text(a.name.isEmpty ? a.symbol : '${a.symbol} · ${a.name}'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(chainName(a.network), style: caption),
                Text(
                  l.discoveredBalance('${a.quantity} ${a.symbol}'),
                  style: caption,
                ),
              ],
            ),
          ),
        ),
        SectionBody(
          child: OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: FynonaTokens.space8,
            children: [
              for (final action in actions)
                if (action.primary)
                  FilledButton.tonal(
                    key: action.key,
                    onPressed: busy ? null : action.onPressed,
                    child: Text(action.label, semanticsLabel: action.semantics),
                  )
                else
                  TextButton(
                    key: action.key,
                    onPressed: busy ? null : action.onPressed,
                    child: Text(action.label, semanticsLabel: action.semantics),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Action {
  const _Action({
    required this.key,
    required this.label,
    required this.semantics,
    required this.onPressed,
    this.primary = false,
  });

  final Key key;
  final String label;
  final String semantics;
  final VoidCallback onPressed;
  final bool primary;
}
