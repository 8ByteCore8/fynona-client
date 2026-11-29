import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../l10n/gen/app_localizations.dart';
import 'auth_widgets.dart';

const resendVerificationKey = ValueKey('resend-verification');
const resendVerificationEmailKey = ValueKey('resend-verification-email');
const resendCountdownKey = ValueKey('resend-verification-countdown');

/// How long the button stays off after a send: the server's per-email
/// cooldown (one letter a minute).
const resendCooldown = Duration(seconds: 60);

/// «Send the email again» (`POST /v1/auth/email/verify/resend`, SEC-3).
///
/// The server answers `202` whether or not the address is registered, so the
/// confirmation is neutral. After a send the button is off for
/// [resendCooldown]; a `429` shows its text and counts down its
/// `Retry-After`. Without [email] the widget asks for the address itself,
/// prefilled with [initialEmail].
class ResendVerification extends ConsumerStatefulWidget {
  const ResendVerification({super.key, this.email, this.initialEmail});

  /// The address to send to, read on every tap.
  final ValueGetter<String>? email;

  /// The prefill of the own address field when [email] is null.
  final String? initialEmail;

  @override
  ConsumerState<ResendVerification> createState() => _ResendVerificationState();
}

class _ResendVerificationState extends ConsumerState<ResendVerification> {
  final _formKey = GlobalKey<FormState>();
  late final _address = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  bool _sent = false;
  Object? _error;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _address.dispose();
    super.dispose();
  }

  void _countDown(Duration wait) {
    _timer?.cancel();
    _secondsLeft = wait.inSeconds;
    if (_secondsLeft <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final email = (widget.email?.call() ?? _address.text).trim();
    if (_busy || _secondsLeft > 0) return;
    if (!(_formKey.currentState?.validate() ?? true)) return;
    if (validateEmail(l, email) != null) {
      setState(() {
        _sent = false;
        _error = const FormatException();
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _sent = false;
    });
    try {
      await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.auth.resendVerificationEmail(
              body: VerificationResendRequest(email: Email(email)),
            ),
          );
      if (!mounted) return;
      setState(() {
        _sent = true;
        _countDown(resendCooldown);
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        if (e case ApiProblemException(status: 429, :final retryAfter?)) {
          _countDown(retryAfter);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = _error;
    final waiting = _secondsLeft > 0;
    final countdown = l.authResendCountdown(_secondsLeft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.email == null)
          Form(
            key: _formKey,
            child: TextFormField(
              key: resendVerificationEmailKey,
              controller: _address,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: (_) => _send(),
              decoration: InputDecoration(labelText: l.authEmail),
              validator: (v) => validateEmail(l, v),
            ),
          ),
        if (_sent) AuthMessage(l.authResendSent),
        if (error != null)
          AuthMessage(
            error is FormatException
                ? l.authEmailInvalid
                : authErrorText(l, error),
            error: true,
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space16),
          child: Semantics(
            button: true,
            enabled: !_busy && !waiting,
            label: l.authResendAction,
            value: waiting ? countdown : null,
            excludeSemantics: true,
            child: OutlinedButton(
              key: resendVerificationKey,
              onPressed: _busy || waiting ? null : _send,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l.authResendAction),
            ),
          ),
        ),
        if (waiting)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
            child: Semantics(
              label: countdown,
              excludeSemantics: true,
              child: Text(
                countdown,
                key: resendCountdownKey,
                textAlign: TextAlign.center,
                style: FynonaTypography.caption.copyWith(
                  color: context.fynonaColors.contentSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
