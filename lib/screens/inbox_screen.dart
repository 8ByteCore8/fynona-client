import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../notifications/inbox.dart';
import '../shell/router.dart';
import 'account/account_widgets.dart' show formatDateTime;
import 'links/paged_footer.dart';
import 'profiles/profile_labels.dart' show problemText;

const inboxListKey = ValueKey('inbox-list');
const inboxEmptyKey = ValueKey('inbox-empty');
const inboxReadAllKey = ValueKey('inbox-read-all');

/// Key of the inbox row of the notification [id].
ValueKey<String> inboxItemKey(String id) => ValueKey('inbox-item-$id');

/// Unread rows first, each part newest first as the server sends them.
List<InboxItem> unreadFirst(List<InboxItem> items) => [
  for (final item in items)
    if (item.readAt == null) item,
  for (final item in items)
    if (item.readAt != null) item,
];

/// Ще → Сповіщення (M7, D4): every notification the server made, with its
/// title and body in the app language; unread ones first and marked, pull
/// to refresh, «Прочитати все». A tap opens where the notification leads
/// and marks it read.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final language = Localizations.localeOf(context).languageCode;
    final wide = !WindowSizeClass.of(MediaQuery.sizeOf(context).width)
        .usesBottomBar;
    final provider = inboxProvider(language);
    final page = ref.watch(provider);
    final unread =
        ref.watch(unreadNotificationsProvider(language)).value?.length ?? 0;
    final items = unreadFirst(page.items);
    final anyUnread = unread > 0 || items.any((i) => i.readAt == null);
    void loadMore() {
      if (!page.loading && page.hasMore && page.error == null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(provider.notifier).loadMore(),
        );
      }
    }

    Future<void> refresh() async {
      ref
        ..invalidate(provider)
        ..invalidate(unreadNotificationsProvider(language));
      await ref.read(provider.notifier).loadMore();
    }

    Future<void> readAll() async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await markAllInboxRead(
          ProviderScope.containerOf(context, listen: false),
        );
      } on Object catch (e) {
        messenger.showSnackBar(SnackBar(content: Text(problemText(l, e))));
      }
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: CustomScrollView(
        key: inboxListKey,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          FynonaSliverHeader(
            wide: wide,
            title: Row(
              children: [
                BackButton(onPressed: () => context.go(morePath)),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l.moreNotifications,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FynonaTypography.title.copyWith(
                        color: c.contentPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            summary: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: inboxReadAllKey,
                onPressed: anyUnread ? readAll : null,
                child: Text(
                  l.inboxReadAll,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: items.length + 1,
            itemBuilder: (context, i) {
              if (i >= items.length - prefetchRows) loadMore();
              if (i == items.length) {
                return PagedFooter(
                  page: page,
                  onRetry: ref.read(provider.notifier).loadMore,
                  empty: l.inboxEmpty,
                  emptyKey: inboxEmptyKey,
                );
              }
              return InboxTile(item: items[i]);
            },
          ),
          SliverPadding(
            padding: EdgeInsetsDirectional.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

/// One notification: a dot and a strong title while unread, the body and
/// when it came; one labelled button for screen readers.
class InboxTile extends ConsumerWidget {
  const InboxTile({super.key, required this.item});

  final InboxItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final unread = item.readAt == null;
    final when = formatDateTime(context, item.createdAt);
    return Semantics(
      key: inboxItemKey(item.id),
      button: true,
      excludeSemantics: true,
      label: [
        if (unread) l.inboxUnreadItem(item.title) else item.title,
        item.body,
        when,
      ].join('\n'),
      onTap: () => _open(context),
      // Its own ink layer: page transitions paint a background over the
      // route's Material.
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: () => _open(context),
          leading: Icon(
            unread ? Icons.circle : Icons.circle_outlined,
            size: FynonaTokens.space10,
            color: unread ? c.accentBase : c.contentTertiary,
          ),
          title: Text(
            item.title,
            style: FynonaTypography.rowTitle.copyWith(
              color: c.contentPrimary,
              fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.body,
                style: FynonaTypography.body.copyWith(
                  color: c.contentSecondary,
                ),
              ),
              Text(
                when,
                style: FynonaTypography.caption.copyWith(
                  color: c.contentTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) => openInboxItem(
    ProviderScope.containerOf(context, listen: false),
    item,
    GoRouter.of(context).go,
  );
}
