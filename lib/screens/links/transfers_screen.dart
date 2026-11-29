import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/links.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/profile_switcher.dart';
import '../../shell/router.dart';
import 'link_widgets.dart';
import 'paged_footer.dart';

const transfersHeaderKey = ValueKey('transfers-header');
const transfersListKey = ValueKey('transfers-list');
const transfersEmptyKey = ValueKey('transfers-empty');
const transfersSuggestedOnlyKey = ValueKey('transfers-suggested-only');

/// Ще → Перекази (DOM-40…DOM-44): the links of the profile context, newest
/// first, with what each status allows (confirm, reject, break); one
/// compact switch above the list shows only the suggestions.
class TransfersScreen extends ConsumerWidget {
  const TransfersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final wide = !WindowSizeClass.of(MediaQuery.sizeOf(context).width)
        .usesBottomBar;
    final page = ref.watch(linksProvider);
    final suggestedOnly = ref.watch(linkSuggestedOnlyProvider);
    void loadMore() {
      if (!page.loading && page.hasMore && page.error == null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(linksProvider.notifier).loadMore(),
        );
      }
    }

    return CustomScrollView(
      key: transfersListKey,
      slivers: [
        FynonaSliverHeader(
          surfaceKey: transfersHeaderKey,
          wide: wide,
          title: Row(
            children: [
              BackButton(onPressed: () => context.go(morePath)),
              const Expanded(child: ProfileSwitcher()),
            ],
          ),
          summary: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.moreTransfers,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FynonaTypography.headerLabel.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Semantics(
                  button: true,
                  toggled: suggestedOnly,
                  child: InkWell(
                    key: transfersSuggestedOnlyKey,
                    onTap: () => ref
                        .read(linkSuggestedOnlyProvider.notifier)
                        .set(!suggestedOnly),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          suggestedOnly
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: FynonaTokens.sizeAvatarIcon,
                          color: c.contentSecondary,
                        ),
                        const SizedBox(width: FynonaTokens.space4),
                        Flexible(
                          child: Text(
                            l.linksSuggestedOnly,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FynonaTypography.headerLabel.copyWith(
                              color: c.contentSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: page.items.length + 1,
          itemBuilder: (context, i) {
            if (i >= page.items.length - prefetchRows) loadMore();
            if (i == page.items.length) {
              return PagedFooter(
                page: page,
                onRetry: ref.read(linksProvider.notifier).loadMore,
                empty: l.linksEmpty,
                emptyKey: transfersEmptyKey,
              );
            }
            return LinkTile(link: page.items[i]);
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
