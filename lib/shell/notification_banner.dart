import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../notifications/inbox.dart';

/// Key of the in-app banner of a new notification.
const notificationBannerKey = ValueKey('shell-notification-banner');

/// Key of the banner's close button.
const notificationBannerCloseKey = ValueKey('shell-notification-banner-close');

/// While the app is open, a notification that arrives shows here (the only
/// channel on desktop, D11): its inbox row's title and body, read by REST
/// after the `notification` event (live_updates.dart). A tap opens where it
/// leads and marks it read; closing marks nothing. Unread notifications the
/// app found at start are not new and stay in the inbox.
class NotificationBanner extends ConsumerStatefulWidget {
  const NotificationBanner({super.key});

  @override
  ConsumerState<NotificationBanner> createState() => _NotificationBannerState();
}

class _NotificationBannerState extends ConsumerState<NotificationBanner> {
  /// The unread ids already known; null until the first answer.
  Set<String>? _seen;
  InboxItem? _shown;

  void _onUnread(List<InboxItem> items) {
    final seen = _seen;
    _seen = {...?seen, for (final item in items) item.id};
    if (seen == null) return;
    final fresh = items.where((item) => !seen.contains(item.id)).firstOrNull;
    if (fresh != null) setState(() => _shown = fresh);
  }

  void _close() => setState(() => _shown = null);

  void _open(InboxItem item) {
    _close();
    openInboxItem(
      ProviderScope.containerOf(context, listen: false),
      item,
      GoRouter.of(context).go,
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    ref.listen(unreadNotificationsProvider(language), (_, next) {
      if (next case AsyncData(:final value)) _onUnread(value);
    });
    final item = _shown;
    if (item == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    return Padding(
      padding: const EdgeInsetsDirectional.all(FynonaTokens.space8),
      child: Material(
        key: notificationBannerKey,
        color: Color.alphaBlend(c.surfaceSheetTint, c.surfaceContainerHigh),
        borderRadius: BorderRadius.circular(FynonaTokens.radiusRow),
        elevation: 4,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                button: true,
                excludeSemantics: true,
                label: l.inboxBannerLabel(item.title, item.body),
                onTap: () => _open(item),
                child: InkWell(
                  onTap: () => _open(item),
                  borderRadius: BorderRadius.circular(FynonaTokens.radiusRow),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: FynonaTokens.space16,
                      top: FynonaTokens.space10,
                      bottom: FynonaTokens.space10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: c.accentBase,
                        ),
                        const SizedBox(width: FynonaTokens.space10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.title,
                                style: FynonaTypography.rowTitle.copyWith(
                                  color: c.contentPrimary,
                                ),
                              ),
                              Text(
                                item.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: FynonaTypography.body.copyWith(
                                  color: c.contentSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: notificationBannerCloseKey,
              tooltip: l.commonClose,
              onPressed: _close,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
