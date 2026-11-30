import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/links.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/profile_switcher.dart';
import '../../shell/router.dart';
import '../operations/operation_labels.dart';
import '../operations/receipt_widgets.dart';
import '../profiles/profile_labels.dart';
import 'paged_footer.dart';

/// Key of the Звірка header surface (work-zone tests measure it).
const reconciliationHeaderKey = ValueKey('reconciliation-header');

/// Key of the Звірка scroll view.
const reconciliationListKey = ValueKey('reconciliation-list');

const reconciliationEmptyKey = ValueKey('reconciliation-empty');
const reconciliationScopeKey = ValueKey('reconciliation-scope');

ValueKey<String> unreconciledKey(String postingId) =>
    ValueKey('unreconciled-$postingId');

/// The choice of Звірка that lists unmatched card receipts (DOM-53).
const receiptsChoice = 'receipts';

ValueKey<String> reconciliationScopeChoiceKey(String? scope) =>
    ValueKey('reconciliation-scope-${scope ?? 'all'}');

/// The name of a service account of the reconciliation (DOM-13).
String scopeLabel(AppLocalizations l, ReconciliationScope? scope) =>
    switch (scope) {
      null => l.reconciliationScopeAll,
      ReconciliationScopeKnown(:final value) => switch (value) {
        ReconciliationScopeValue.inTransit => l.reconciliationScopeInTransit,
        ReconciliationScopeValue.acquiring => l.reconciliationScopeAcquiring,
        ReconciliationScopeValue.interProfile =>
          l.reconciliationScopeInterProfile,
      },
      ReconciliationScopeUnknown(:final rawValue) => rawValue,
    };

/// Ще → Звірка (DOM-43): what is left on «В пути» and «Расчёты с
/// эквайрингом», oldest first, each with its amount, currency and age.
/// The list follows the work-zone rule (CLI-20, CLI-21): one collapsing
/// header with the profile switcher and one compact row with the service
/// account filter.
class ReconciliationScreen extends ConsumerWidget {
  const ReconciliationScreen({super.key});

  Future<void> _chooseScope(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final current = ref.read(reconciliationScopeProvider);
    final receipts = ref.read(reconciliationReceiptsProvider);
    final choices = <ReconciliationScope?>[
      null,
      ReconciliationScope.inTransit,
      ReconciliationScope.acquiring,
    ];
    final picked = await showModalBottomSheet<(ReconciliationScope?, bool)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in choices)
                ListTile(
                  key: reconciliationScopeChoiceKey(s?.toJson()),
                  title: Text(scopeLabel(l, s)),
                  selected: !receipts && s?.toJson() == current?.toJson(),
                  onTap: () => Navigator.pop(context, (s, false)),
                ),
              ListTile(
                key: reconciliationScopeChoiceKey(receiptsChoice),
                title: Text(l.reconciliationScopeReceipts),
                selected: receipts,
                onTap: () => Navigator.pop(context, (current, true)),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      ref.read(reconciliationScopeProvider.notifier).set(picked.$1);
      ref.read(reconciliationReceiptsProvider.notifier).set(picked.$2);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final wide = !WindowSizeClass.of(MediaQuery.sizeOf(context).width)
        .usesBottomBar;
    final receipts = ref.watch(reconciliationReceiptsProvider);
    final Paged<Object> page = receipts
        ? ref.watch(unmatchedReceiptsProvider)
        : ref.watch(reconciliationProvider);
    PagedNotifier<Object> notifier() => receipts
        ? ref.read(unmatchedReceiptsProvider.notifier)
        : ref.read(reconciliationProvider.notifier);
    final scope = ref.watch(reconciliationScopeProvider);
    final style = FynonaTypography.headerLabel.copyWith(
      color: c.contentSecondary,
    );
    void loadMore() {
      if (!page.loading && page.hasMore && page.error == null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => notifier().loadMore(),
        );
      }
    }

    return CustomScrollView(
      key: reconciliationListKey,
      slivers: [
        FynonaSliverHeader(
          surfaceKey: reconciliationHeaderKey,
          wide: wide,
          title: Row(
            children: [
              BackButton(onPressed: () => context.go(morePath)),
              const Expanded(child: ProfileSwitcher()),
            ],
          ),
          summary: Semantics(
            button: true,
            child: InkWell(
              key: reconciliationScopeKey,
              onTap: () => _chooseScope(context, ref),
              child: Row(
                children: [
                  Icon(
                    Icons.fact_check_outlined,
                    size: FynonaTokens.sizeAvatarIcon,
                    color: style.color,
                  ),
                  const SizedBox(width: FynonaTokens.space4),
                  Flexible(
                    child: Text(
                      [
                        l.moreReconciliation,
                        receipts
                            ? l.reconciliationScopeReceipts
                            : scopeLabel(l, scope),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: page.items.length + 1,
          itemBuilder: (context, i) {
            if (i >= page.items.length - prefetchRows) loadMore();
            if (i == page.items.length) {
              return PagedFooter(
                page: page,
                onRetry: notifier().loadMore,
                empty: receipts
                    ? l.reconciliationReceiptsEmpty
                    : l.reconciliationEmpty,
                emptyKey: reconciliationEmptyKey,
              );
            }
            return switch (page.items[i]) {
              final Receipt receipt => UnmatchedReceiptRow(receipt: receipt),
              final Unreconciled item => UnreconciledRow(item: item),
              _ => const SizedBox.shrink(),
            };
          },
        ),
        SliverPadding(
          padding: EdgeInsetsDirectional.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

/// One unreconciled posting: its amount with the currency as the server
/// wrote it, the service account, the date and the age in days. Opens its
/// operation.
class UnreconciledRow extends StatelessWidget {
  const UnreconciledRow({super.key, required this.item});

  final Unreconciled item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final amount = Text(
      formatMoney(item.amount),
      style: FynonaTypography.rowTitle.copyWith(
        color: amountColor(c, item.amount),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >
        FynonaTokens.textScaleStackRowsAt;
    final details = Text(
      [
        scopeLabel(l, item.scope),
        formatDay(context, item.localDate),
      ].join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: FynonaTypography.caption.copyWith(color: c.contentSecondary),
    );
    final age = Text(
      l.reconciliationAge(item.ageDays),
      style: FynonaTypography.rowTitle.copyWith(color: c.contentPrimary),
    );
    return MergeSemantics(
      key: unreconciledKey(item.postingId),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.go(operationPath(item.operationId)),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal:
                  FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
              vertical: FynonaTokens.spaceRowBlock,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [age, if (stacked) amount, details],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: FynonaTokens.spaceRowGap),
                  amount,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
