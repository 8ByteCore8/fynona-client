import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart';
import '../../api/api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../push/devices.dart';
import '../../push/push.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show amountWire;
import 'account_widgets.dart';

/// Key of the switch of the notification kind [kind] (its wire name).
ValueKey<String> notificationKindKey(String kind) =>
    ValueKey('notifications-kind-$kind');

const thresholdAmountKey = ValueKey('notifications-threshold-amount');
const thresholdCurrencyKey = ValueKey('notifications-threshold-currency');
const thresholdCurrentKey = ValueKey('notifications-threshold-current');
const notificationsSaveKey = ValueKey('notifications-save');
const pushOffKey = ValueKey('notifications-push-off');
const pushAllowKey = ValueKey('notifications-push-allow');
const pushUnavailableKey = ValueKey('notifications-push-unavailable');

/// The currencies a large-inflow threshold can be in.
const thresholdCurrencies = ['UAH', 'USD', 'EUR'];

/// A positive amount with at most two decimals, as the server takes it.
final _thresholdAmount = RegExp(r'^[0-9]+(\.[0-9]{1,2})?$');

/// Whether [wire] is a threshold amount the server accepts.
bool validThresholdAmount(String wire) =>
    _thresholdAmount.hasMatch(wire) && RegExp('[1-9]').hasMatch(wire);

/// Ще → Налаштування сповіщень (M7): whether pushes are allowed here, one switch per
/// notification kind and the large-inflow threshold, saved with `If-Match`.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SettingsPage(
      title: l.moreNotificationSettings,
      children: [
        const _PushStatus(),
        AsyncSection(
          provider: notificationPreferencesProvider,
          data: (preferences) => _Preferences(preferences: preferences),
        ),
      ],
    );
  }
}

/// The push permission of this device: nothing when allowed, a line and a
/// button that asks when not, a line when the build has no push channel.
class _PushStatus extends ConsumerWidget {
  const _PushStatus();

  Future<void> _allow(WidgetRef ref) async {
    final registrar = ref.read(pushRegistrarProvider);
    if (registrar == null) return;
    final permission = await registrar.requestPermission();
    ref.invalidate(pushPermissionProvider);
    if (permission == PushPermission.granted) {
      await ref.read(deviceRegistryProvider)?.sync();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final style = FynonaTypography.body.copyWith(
      color: context.fynonaColors.contentSecondary,
    );
    return switch (ref.watch(pushPermissionProvider).value) {
      PushPermission.denied => SectionBody(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.notificationsPushOff, key: pushOffKey, style: style),
              const SizedBox(height: FynonaTokens.space8),
              OutlinedButton(
                key: pushAllowKey,
                onPressed: () => _allow(ref),
                child: Text(l.notificationsPushAllow),
              ),
            ],
          ),
        ),
      ),
      PushPermission.unavailable => SectionBody(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space16),
          child: Text(
            l.notificationsPushUnavailable,
            key: pushUnavailableKey,
            style: style,
          ),
        ),
      ),
      PushPermission.granted || null => const SizedBox.shrink(),
    };
  }
}

class _Preferences extends ConsumerStatefulWidget {
  const _Preferences({required this.preferences});

  final Versioned<NotificationPreferences> preferences;

  @override
  ConsumerState<_Preferences> createState() => _PreferencesState();
}

class _PreferencesState extends ConsumerState<_Preferences> with AuthFormState {
  NotificationPreferences get _saved => widget.preferences.value;

  late bool _connectionAttention;
  late bool _fopLimit;
  late bool _largeInflow;
  late bool _exportReady;
  final _amount = TextEditingController();
  late String _currency;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_Preferences old) {
    super.didUpdateWidget(old);
    if (old.preferences.etag != widget.preferences.etag) _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _load() {
    _connectionAttention = _saved.connectionAttention;
    _fopLimit = _saved.fopLimit;
    _largeInflow = _saved.largeInflow;
    _exportReady = _saved.exportReady;
    final threshold = _saved.largeInflowThreshold;
    _amount.text = threshold?.amount.toString() ?? '';
    final currency = threshold?.currency.toJson();
    _currency = thresholdCurrencies.contains(currency)
        ? currency!
        : thresholdCurrencies.first;
  }

  /// The threshold change, or null when it stays: an empty `amount` removes
  /// it (the server's convention).
  NotificationThresholdUpdate? get _thresholdUpdate {
    final amount = amountWire(_amount.text);
    final saved = _saved.largeInflowThreshold;
    if (amount.isEmpty) {
      return saved == null
          ? null
          : const NotificationThresholdUpdate(amount: '');
    }
    if (saved != null &&
        saved.amount.toString() == amount &&
        saved.currency.toJson() == _currency) {
      return null;
    }
    return NotificationThresholdUpdate(
      amount: amount,
      currency: NotificationThresholdUpdateCurrency.fromJson(_currency),
    );
  }

  Future<void> _save() {
    final l = AppLocalizations.of(context);
    return submit(() async {
      bool? changed(bool value, bool saved) => value == saved ? null : value;
      final update = NotificationPreferencesUpdate(
        connectionAttention: changed(
          _connectionAttention,
          _saved.connectionAttention,
        ),
        fopLimit: changed(_fopLimit, _saved.fopLimit),
        largeInflow: changed(_largeInflow, _saved.largeInflow),
        exportReady: changed(_exportReady, _saved.exportReady),
        largeInflowThreshold: _thresholdUpdate,
      );
      if (update.toJson().isEmpty) return;
      try {
        await ref
            .read(apiTransportProvider)
            .updateNotificationPreferences(
              update,
              etag: widget.preferences.etag,
            );
        if (mounted) showNotice(context, l.accountSaved);
      } on ApiProblemException catch (e) {
        if (e.code != 'precondition.failed') rethrow;
        if (mounted) showNotice(context, l.notificationsConflict);
      } finally {
        ref.invalidate(notificationPreferencesProvider);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    final threshold = _saved.largeInflowThreshold;
    final current = threshold == null
        ? null
        : l.notificationsThresholdCurrent(
            '${threshold.amount} ${threshold.currency.toJson()}',
          );
    final kinds = [
      (
        'connection_attention',
        l.notificationsConnectionAttention,
        _connectionAttention,
        (bool v) => _connectionAttention = v,
      ),
      (
        'fop_limit',
        l.notificationsFopLimit,
        _fopLimit,
        (bool v) => _fopLimit = v,
      ),
      (
        'large_inflow',
        l.notificationsLargeInflow,
        _largeInflow,
        (bool v) => _largeInflow = v,
      ),
      (
        'export_ready',
        l.notificationsExportReady,
        _exportReady,
        (bool v) => _exportReady = v,
      ),
    ];
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(l.notificationsKinds),
          for (final (kind, label, value, set) in kinds)
            SwitchListTile(
              key: notificationKindKey(kind),
              title: Text(label),
              value: value,
              onChanged: (v) => setState(() => set(v)),
            ),
          SectionTitle(l.notificationsThreshold),
          SectionBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (current != null)
                  Semantics(
                    container: true,
                    label: current,
                    child: ExcludeSemantics(
                      child: Text(
                        current,
                        key: thresholdCurrentKey,
                        style: FynonaTypography.body.copyWith(
                          color: context.fynonaColors.contentSecondary,
                        ),
                      ),
                    ),
                  ),
                TextFormField(
                  key: thresholdAmountKey,
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l.notificationsThresholdAmount,
                    helperText: l.notificationsThresholdHint,
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (v) {
                    final wire = amountWire(v ?? '');
                    return wire.isEmpty || validThresholdAmount(wire)
                        ? null
                        : l.notificationsThresholdInvalid;
                  },
                ),
                // A new version starts the picker again from the saved value.
                KeyedSubtree(
                  key: ValueKey(widget.preferences.etag),
                  child: DropdownButtonFormField<String>(
                    key: thresholdCurrencyKey,
                    initialValue: _currency,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l.notificationsThresholdCurrency,
                    ),
                    items: [
                      for (final c in thresholdCurrencies)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) =>
                        setState(() => _currency = v ?? _currency),
                  ),
                ),
                if (error != null)
                  AuthMessage(authErrorText(l, error), error: true),
                AuthSubmitButton(
                  key: notificationsSaveKey,
                  label: l.commonSave,
                  busy: busy,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
