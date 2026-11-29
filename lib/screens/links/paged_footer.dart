import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/links.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';
import '../profiles/profile_labels.dart';

/// Under the last row of a cursor list: a spinner while a page loads, the
/// failure with a retry, or [empty] when there is nothing.
class PagedFooter extends StatelessWidget {
  const PagedFooter({
    super.key,
    required this.page,
    required this.onRetry,
    required this.empty,
    this.emptyKey,
    this.retryKey,
  });

  final Paged<Object?> page;
  final VoidCallback onRetry;
  final String empty;
  final Key? emptyKey;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = page.error;
    final Widget child;
    if (error != null) {
      child = Row(
        children: [
          Expanded(child: AuthMessage(problemText(l, error), error: true)),
          TextButton(
            key: retryKey,
            onPressed: onRetry,
            child: Text(l.commonRetry),
          ),
        ],
      );
    } else if (page.hasMore) {
      child = const Center(child: CircularProgressIndicator());
    } else if (page.items.isEmpty) {
      child = Text(
        empty,
        key: emptyKey,
        textAlign: TextAlign.center,
        style: FynonaTypography.body.copyWith(
          color: context.fynonaColors.contentSecondary,
        ),
      );
    } else {
      return const SizedBox(height: FynonaTokens.space24);
    }
    return Padding(
      padding: const EdgeInsetsDirectional.all(FynonaTokens.space16),
      child: child,
    );
  }
}

/// Rows left below the last built one when the next page is asked for.
const prefetchRows = 15;
