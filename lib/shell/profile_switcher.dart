import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' show FinanceProfile;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/finance.dart';
import '../l10n/gen/app_localizations.dart';
import '../screens/profiles/profile_labels.dart';

/// Key of the switcher sheet entry of the profile [id]; null is «all
/// profiles».
ValueKey<String> profileOptionKey(String? id) =>
    ValueKey('profile-option-${id ?? 'all'}');

/// A profile context of the switcher (CLI-11).
@immutable
class ProfileOption {
  const ProfileOption({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorOf,
  });

  /// Null for «all profiles».
  final String? id;
  final String Function(AppLocalizations l) name;
  final IconData icon;
  final Color Function(FynonaColors c) colorOf;
}

/// «All profiles» and the user's non-archived profiles (CLI-11, DOM-6); only
/// «all profiles» while the list loads or cannot be read.
final profileOptionsProvider = Provider<List<ProfileOption>>((ref) {
  final profiles = ref.watch(financeProfilesProvider).value ?? const [];
  return [
    ProfileOption(
      id: null,
      name: (l) => l.profileAll,
      icon: Icons.layers_rounded,
      colorOf: (c) => c.accentBase,
    ),
    for (final (i, profile) in profiles.where((p) => !p.archived).indexed)
      _option(profile, i),
  ];
});

ProfileOption _option(FinanceProfile profile, int index) => ProfileOption(
  id: profile.id,
  name: (_) => profile.name,
  icon: templateIcon(profile.template),
  colorOf: (c) => profileColor(c, index),
);

/// Profile switcher slot at the top of Огляд, Операції, Аналітика.
class ProfileSwitcher extends ConsumerWidget {
  const ProfileSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final options = ref.watch(profileOptionsProvider);
    final selectedId = ref.watch(selectedProfileProvider);
    // A remembered profile that is gone or archived shows as «all profiles».
    final selected = options.firstWhere(
      (o) => o.id == selectedId,
      orElse: () => options.first,
    );
    final name = selected.name(l);
    return ProfileSwitcherButton(
      name: name,
      color: selected.colorOf(colors),
      icon: selected.icon,
      semanticLabel: l.profileSwitcherLabel(name),
      onPressed: () => _pick(context, ref, selected.id),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, String? selectedId) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => Consumer(
          builder: (context, ref, _) {
            final l = AppLocalizations.of(context);
            final colors = context.fynonaColors;
            final options = ref.watch(profileOptionsProvider);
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
                          l.profileSheetTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    for (final option in options)
                      ListTile(
                        key: profileOptionKey(option.id),
                        leading: Icon(
                          option.icon,
                          color: option.colorOf(colors),
                        ),
                        title: Text(option.name(l)),
                        selected: option.id == selectedId,
                        trailing: option.id == selectedId
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () {
                          ref
                              .read(selectedProfileProvider.notifier)
                              .select(option.id);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      );
}

/// Selects the profile [profileId] a link names (e.g. the FOP card of a
/// `fop_limit` notification) once it opens, then shows [child]; the user's
/// later choice in the switcher stands.
class ProfileFromLink extends ConsumerStatefulWidget {
  const ProfileFromLink({
    super.key,
    required this.profileId,
    required this.child,
  });

  final String? profileId;
  final Widget child;

  @override
  ConsumerState<ProfileFromLink> createState() => _ProfileFromLinkState();
}

class _ProfileFromLinkState extends ConsumerState<ProfileFromLink> {
  @override
  void initState() {
    super.initState();
    _select();
  }

  @override
  void didUpdateWidget(ProfileFromLink old) {
    super.didUpdateWidget(old);
    if (old.profileId != widget.profileId) _select();
  }

  /// After the frame: a provider must not change while the tree builds.
  void _select() {
    final id = widget.profileId;
    if (id == null || id.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(selectedProfileProvider.notifier).select(id);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
