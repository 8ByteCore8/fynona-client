// CLI auth screens (SEC-1, SEC-2, SEC-3): sign up, sign in, check email,
// email link, forgot and reset password, TOTP or recovery code, web
// passkey, Apple and Google stubs; uk/ru/en and screen-reader labels.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/app.dart';
import 'package:fynona/auth/auth.dart';
import 'package:fynona/screens/auth/auth_widgets.dart';
import 'package:fynona/screens/auth/password_screens.dart';
import 'package:fynona/screens/auth/resend_verification.dart';
import 'package:fynona/screens/more_screen.dart' show signOutKey;
import 'package:fynona/screens/auth/sign_in_screen.dart';
import 'package:fynona/screens/auth/sign_up_screen.dart';
import 'package:fynona/shell/app_shell.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/harness.dart';

late FakeAuthServer server;
late MemoryRefreshTokenStore store;

Future<void> pumpSignedOut(
  WidgetTester tester, {
  String at = signInPath,
  List<Locale> locales = const [Locale('uk')],
  PasskeyAuthenticator? passkey,
}) => pumpApp(
  tester,
  signedIn: false,
  initialLocation: at,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  store: store,
  overrides: [passkeyAuthenticatorProvider.overrideWithValue(passkey)],
);

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(FynonaApp)));

Future<void> signIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(signInEmailKey), email);
  await tester.enterText(find.byKey(signInPasswordKey), password);
  await tester.tap(find.byKey(signInSubmitKey));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    server = FakeAuthServer();
    store = MemoryRefreshTokenStore();
  });

  group('every auth screen is localized and labelled', () {
    const screens = {
      signInPath: ('Вхід', 'Вход', 'Sign in'),
      signUpPath: ('Реєстрація', 'Регистрация', 'Create an account'),
      forgotPasswordPath: (
        'Відновлення пароля',
        'Восстановление пароля',
        'Reset your password',
      ),
      '$resetPasswordPath?token=good': (
        'Новий пароль',
        'Новый пароль',
        'New password',
      ),
      '$verifyEmailPath?token=good': (
        'Підтвердження пошти',
        'Подтверждение почты',
        'Email confirmation',
      ),
    };
    for (final MapEntry(key: path, value: titles) in screens.entries) {
      for (final (lang, title) in [
        ('uk', titles.$1),
        ('ru', titles.$2),
        ('en', titles.$3),
      ]) {
        testWidgets('$path in $lang', (tester) async {
          final handle = tester.ensureSemantics();
          await pumpSignedOut(tester, at: path, locales: [Locale(lang)]);
          expect(find.text(title), findsWidgets);
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          handle.dispose();
        });
      }
    }
  });

  group('sign in', () {
    testWidgets('unknown email and wrong password read the same', (
      tester,
    ) async {
      await pumpSignedOut(tester);
      await signIn(tester, 'nobody@example.com', 'right-password');
      expect(find.text('Неправильна пошта або пароль'), findsOneWidget);
      await signIn(tester, 'user@example.com', 'wrong-password');
      expect(find.text('Неправильна пошта або пароль'), findsOneWidget);
      expect(find.byKey(navBarKey), findsNothing);
    });

    testWidgets('fields are validated before any request', (tester) async {
      await pumpSignedOut(tester);
      await signIn(tester, 'not-an-email', '');
      expect(find.text('Введіть адресу пошти'), findsOneWidget);
      expect(find.text('Введіть пароль'), findsOneWidget);
      expect(server.to('/v1/auth/login'), isEmpty);
    });

    testWidgets('a right password opens the app shell', (tester) async {
      await pumpSignedOut(tester);
      await signIn(tester, 'user@example.com', 'right-password');
      expect(find.byKey(navBarKey), findsOneWidget);
      expect(await store.read(), 'r1');
      final login = server.to('/v1/auth/login').single;
      expect(login.headers, isNot(contains('Idempotency-Key')));
      expect(FakeAuthServer.bodyOf(login)['token_delivery'], 'body');
    });
  });

  group('second factor (202 + POST /v1/auth/login/mfa)', () {
    setUp(() => server.totp = true);

    testWidgets('a TOTP code completes the sign-in', (tester) async {
      await pumpSignedOut(tester);
      await signIn(tester, 'user@example.com', 'right-password');
      expect(find.text('Підтвердження входу'), findsWidgets);
      expect(find.byKey(navBarKey), findsNothing);
      expect(await store.read(), isNull);

      await tester.enterText(find.byKey(mfaCodeKey), '000000');
      await tester.tap(find.byKey(mfaSubmitKey));
      await tester.pumpAndSettle();
      expect(find.text('Неправильний код'), findsOneWidget);

      await tester.enterText(find.byKey(mfaCodeKey), '123456');
      await tester.tap(find.byKey(mfaSubmitKey));
      await tester.pumpAndSettle();
      expect(find.byKey(navBarKey), findsOneWidget);
      final mfa = FakeAuthServer.bodyOf(server.to('/v1/auth/login/mfa').last);
      expect(mfa, {
        'mfa_token': 'm1',
        'code': '123456',
        'token_delivery': 'body',
      });
    });

    testWidgets('a recovery code works too; screen is labelled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedOut(tester, locales: const [Locale('en')]);
      await signIn(tester, 'user@example.com', 'right-password');
      expect(unlabelledInteractiveNodes(tester), isEmpty);
      await tester.tap(find.byKey(mfaToggleKey));
      await tester.pumpAndSettle();
      expect(find.text('Recovery code'), findsOneWidget);
      await tester.enterText(find.byKey(mfaCodeKey), 'ABCD-EFGH');
      await tester.tap(find.byKey(mfaSubmitKey));
      await tester.pumpAndSettle();
      expect(find.byKey(navBarKey), findsOneWidget);
      handle.dispose();
    });

    testWidgets('without a challenge the screen sends back to sign-in', (
      tester,
    ) async {
      await pumpSignedOut(tester, at: mfaPath);
      expect(find.text('Час вийшов. Увійдіть ще раз'), findsOneWidget);
    });
  });

  group('passkey sign-in (web)', () {
    testWidgets('hidden where passkeys are not offered', (tester) async {
      await pumpSignedOut(tester);
      expect(find.byKey(passkeyButtonKey), findsNothing);
    });

    testWidgets('the browser assertion opens the session', (tester) async {
      Map<String, Object?>? seenOptions;
      await pumpSignedOut(
        tester,
        passkey: (options) async {
          seenOptions = options;
          return {'id': 'cred', 'type': 'public-key'};
        },
      );
      await tester.tap(find.byKey(passkeyButtonKey));
      await tester.pumpAndSettle();
      expect(seenOptions, {
        'publicKey': {'challenge': 'Y2hhbGxlbmdl'},
      });
      final finish = FakeAuthServer.bodyOf(
        server.to('/v1/auth/passkeys/login').single,
      );
      expect(finish['credential'], {'id': 'cred', 'type': 'public-key'});
      expect(find.byKey(navBarKey), findsOneWidget);
    });

    testWidgets('a cancelled ceremony shows an error', (tester) async {
      await pumpSignedOut(
        tester,
        passkey: (_) async => throw StateError('cancelled'),
      );
      await tester.tap(find.byKey(passkeyButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Не вдалося увійти з ключем доступу'), findsOneWidget);
      expect(server.to('/v1/auth/passkeys/login'), isEmpty);
    });
  });

  group('Apple and Google sign-in (stubs while /v1/meta has them off)', () {
    const apple = IdentityProvider.apple;
    const google = IdentityProvider.google;

    OutlinedButton button(WidgetTester tester, IdentityProvider provider) =>
        tester.widget<OutlinedButton>(
          find.byKey(identityProviderButtonKey(provider)),
        );

    List<RequestOptions> oauthRequests() => [
      for (final r in server.requests)
        if (r.path.startsWith('/v1/auth/oauth/')) r,
    ];

    for (final path in [signInPath, signUpPath]) {
      for (final (lang, appleLabel, googleLabel, soon) in [
        ('uk', 'Увійти через Apple', 'Увійти через Google', 'Скоро'),
        ('ru', 'Войти через Apple', 'Войти через Google', 'Скоро'),
        ('en', 'Sign in with Apple', 'Sign in with Google', 'Coming soon'),
      ]) {
        testWidgets('$path in $lang: disabled with «$soon», announced so', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await pumpSignedOut(tester, at: path, locales: [Locale(lang)]);
          for (final (provider, label) in [
            (apple, appleLabel),
            (google, googleLabel),
          ]) {
            expect(button(tester, provider).onPressed, isNull);
            expect(
              tester.getSemantics(
                find.byKey(identityProviderButtonKey(provider)),
              ),
              matchesSemantics(
                label: '$label\n$soon',
                isButton: true,
                hasEnabledState: true,
                isEnabled: false,
              ),
            );
          }
          expect(find.text(soon), findsNWidgets(2));
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          handle.dispose();
        });
      }

      testWidgets('$path: tapping a stub calls no provider route', (
        tester,
      ) async {
        await pumpSignedOut(tester, at: path);
        for (final provider in IdentityProvider.values) {
          await tester.ensureVisible(
            find.byKey(identityProviderButtonKey(provider)),
          );
          await tester.tap(
            find.byKey(identityProviderButtonKey(provider)),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
        }
        expect(server.to('/v1/meta'), isNotEmpty);
        expect(oauthRequests(), isEmpty);
        expect(find.byKey(navBarKey), findsNothing);
      });

      testWidgets('$path fits a small phone at text scale 2.0', (tester) async {
        await pumpApp(
          tester,
          size: const Size(320, 568),
          textScale: 2,
          signedIn: false,
          initialLocation: path,
          transport: fakeApiTransport(server.adapter),
          store: store,
        );
        for (final provider in IdentityProvider.values) {
          await tester.ensureVisible(
            find.byKey(identityProviderButtonKey(provider)),
          );
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the passkey button comes first, then Apple and Google', (
      tester,
    ) async {
      await pumpSignedOut(tester, passkey: (_) async => const {});
      final passkeyTop = tester.getTopLeft(find.byKey(passkeyButtonKey)).dy;
      final appleTop = tester
          .getTopLeft(find.byKey(identityProviderButtonKey(apple)))
          .dy;
      final googleTop = tester
          .getTopLeft(find.byKey(identityProviderButtonKey(google)))
          .dy;
      expect(passkeyTop, lessThan(appleTop));
      expect(appleTop, lessThan(googleTop));
    });

    testWidgets('a server turning a provider on is not enough without a flow', (
      tester,
    ) async {
      server.features = {'sign_in_apple': true, 'sign_in_google': true};
      await pumpSignedOut(tester);
      expect(button(tester, apple).onPressed, isNull);
      expect(button(tester, google).onPressed, isNull);
      expect(find.text('Скоро'), findsNWidgets(2));
    });

    testWidgets('a provider works only where /v1/meta turns it on', (
      tester,
    ) async {
      server.features = {'sign_in_apple': true, 'sign_in_google': false};
      final ran = <IdentityProvider>[];
      await pumpApp(
        tester,
        signedIn: false,
        initialLocation: signInPath,
        transport: fakeApiTransport(server.adapter),
        store: store,
        overrides: [
          passkeyAuthenticatorProvider.overrideWithValue(null),
          identityProviderSignInsProvider.overrideWithValue({
            apple: () async => ran.add(apple),
            google: () async => ran.add(google),
          }),
        ],
      );
      expect(button(tester, apple).onPressed, isNotNull);
      expect(button(tester, google).onPressed, isNull);
      expect(find.text('Скоро'), findsOneWidget);
      await tester.tap(find.byKey(identityProviderButtonKey(apple)));
      await tester.pumpAndSettle();
      expect(ran, [apple]);
    });

    testWidgets('a /v1/meta that fails leaves both disabled', (tester) async {
      final failing = ScriptedAdapter(
        (o) => o.path == '/v1/meta'
            ? problem(503, 'unavailable')(o)
            : server.adapter.respond(o),
      );
      await pumpApp(
        tester,
        signedIn: false,
        initialLocation: signInPath,
        transport: fakeApiTransport(failing),
        store: store,
        overrides: [
          identityProviderSignInsProvider.overrideWithValue({
            apple: () async {},
            google: () async {},
          }),
        ],
      );
      expect(button(tester, apple).onPressed, isNull);
      expect(button(tester, google).onPressed, isNull);
    });
  });

  group('sign up and email confirmation', () {
    testWidgets('sign-up leads to «check your email»', (tester) async {
      await pumpSignedOut(tester, at: signUpPath);
      await tester.enterText(find.byKey(signUpEmailKey), 'new@example.com');
      await tester.enterText(find.byKey(signUpPasswordKey), 'short');
      await tester.tap(find.byKey(signUpSubmitKey));
      await tester.pumpAndSettle();
      expect(find.text('Щонайменше 8 символів'), findsOneWidget);
      expect(server.to('/v1/auth/register'), isEmpty);

      await tester.enterText(find.byKey(signUpPasswordKey), 'long-enough');
      await tester.tap(find.byKey(signUpSubmitKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('new@example.com'), findsOneWidget);
      expect(find.textContaining('теку «Спам»'), findsOneWidget);
      final registers = server.to('/v1/auth/register');
      expect(registers, hasLength(1));
      expect(FakeAuthServer.bodyOf(registers.single), {
        'email': 'new@example.com',
        'password': 'long-enough',
      });
      expect(registers.single.headers, isNot(contains('Idempotency-Key')));
      final container = containerOf(tester);
      expect(container.read(pendingRegistrationProvider), 'new@example.com');

      await tester.tap(find.byKey(signUpAgainKey));
      await tester.pumpAndSettle();
      expect(find.byKey(signUpSubmitKey), findsOneWidget);
      expect(container.read(pendingRegistrationProvider), isNull);
      expect(server.to('/v1/auth/register'), hasLength(1));
    });

    testWidgets('a 202 says the next step comes by email, whatever the mode', (
      tester,
    ) async {
      await pumpSignedOut(tester, at: signUpPath);
      await tester.enterText(find.byKey(signUpEmailKey), 'guest@example.com');
      await tester.enterText(find.byKey(signUpPasswordKey), 'long-enough');
      await tester.tap(find.byKey(signUpSubmitKey));
      await tester.pumpAndSettle();
      expect(server.to('/v1/auth/register'), hasLength(1));
      expect(
        find.text(
          'Ми надіслали лист на guest@example.com: у ньому наступний крок '
          'реєстрації.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Якщо реєстрація тут лише за запрошеннями, лист пояснить, що '
          'робити далі.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Перейдіть за посиланням'), findsNothing);
    });

    testWidgets('the emailed link confirms the address', (tester) async {
      await pumpSignedOut(tester, at: '$verifyEmailPath?token=good');
      expect(find.text('Пошту підтверджено. Тепер можна увійти'), findsOne);
      expect(FakeAuthServer.bodyOf(server.to('/v1/auth/email/verify').single), {
        'token': 'good',
      });
    });

    testWidgets('a used link says so', (tester) async {
      await pumpSignedOut(tester, at: '$verifyEmailPath?token=used');
      expect(find.text('Посилання недійсне або застаріло'), findsOneWidget);
    });
  });

  group('send the verification email again', () {
    const sent =
        'Якщо цю адресу ще треба підтвердити, ми надіслали на неї новий '
        'лист. Попередні посилання більше не діють.';

    Future<void> signUp(WidgetTester tester) async {
      await pumpSignedOut(tester, at: signUpPath);
      await tester.enterText(find.byKey(signUpEmailKey), 'new@example.com');
      await tester.enterText(find.byKey(signUpPasswordKey), 'long-enough');
      await tester.tap(find.byKey(signUpSubmitKey));
      await tester.pumpAndSettle();
    }

    OutlinedButton button(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(resendVerificationKey));

    testWidgets('after sign-up: 202 shows a neutral note and a 60 s cooldown', (
      tester,
    ) async {
      await signUp(tester);
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pumpAndSettle();

      final resend = server.to('/v1/auth/email/verify/resend').single;
      expect(resend.method, 'POST');
      expect(
        resend.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('idempotency-key')),
        reason: 'the contract exempts /v1/auth/* from Idempotency-Key',
      );
      expect(FakeAuthServer.bodyOf(resend), {'email': 'new@example.com'});
      expect(find.text(sent), findsOneWidget);
      expect(button(tester).onPressed, isNull);
      expect(find.text('Надіслати ще раз можна через 60 с'), findsOneWidget);

      await tester.pump(const Duration(seconds: 59));
      expect(find.text('Надіслати ще раз можна через 1 с'), findsOneWidget);
      expect(button(tester).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(resendCountdownKey), findsNothing);
      expect(button(tester).onPressed, isNotNull);
    });

    testWidgets('429 shows its text and counts down its Retry-After', (
      tester,
    ) async {
      server.resendRetryAfter = 42;
      await signUp(tester);
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pumpAndSettle();

      expect(find.text('Забагато спроб. Спробуйте пізніше'), findsOneWidget);
      expect(
        server.to('/v1/auth/email/verify/resend'),
        hasLength(1),
        reason: 'without Idempotency-Key the 429 is not retried',
      );
      expect(find.text(sent), findsNothing);
      expect(find.text('Надіслати ще раз можна через 42 с'), findsOneWidget);
      expect(button(tester).onPressed, isNull);
      await tester.pump(const Duration(seconds: 42));
      expect(button(tester).onPressed, isNotNull);
    });

    testWidgets('an invalid link offers a resend to a typed address', (
      tester,
    ) async {
      await pumpSignedOut(tester, at: '$verifyEmailPath?token=expired');
      expect(find.text('Посилання недійсне або застаріло'), findsOneWidget);
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pump();
      expect(find.text('Введіть адресу пошти'), findsOneWidget);
      expect(server.to('/v1/auth/email/verify/resend'), isEmpty);

      await tester.enterText(
        find.byKey(resendVerificationEmailKey),
        'late@example.com',
      );
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pumpAndSettle();
      expect(
        FakeAuthServer.bodyOf(server.to('/v1/auth/email/verify/resend').single),
        {'email': 'late@example.com'},
      );
      expect(find.text(sent), findsOneWidget);
      await tester.pump(resendCooldown);
    });

    testWidgets('a confirmed link offers no resend', (tester) async {
      await pumpSignedOut(tester, at: '$verifyEmailPath?token=good');
      expect(find.byKey(resendVerificationKey), findsNothing);
    });

    testWidgets('sign-in of an unconfirmed address offers a resend', (
      tester,
    ) async {
      await pumpSignedOut(tester);
      await signIn(tester, FakeAuthServer.unverifiedEmail, 'right-password');
      expect(
        find.text('Спершу підтвердіть пошту за посиланням з листа'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pumpAndSettle();
      expect(
        FakeAuthServer.bodyOf(server.to('/v1/auth/email/verify/resend').single),
        {'email': FakeAuthServer.unverifiedEmail},
      );
      expect(find.text(sent), findsOneWidget);
      await tester.pump(resendCooldown);
    });

    testWidgets('a wrong password offers no resend', (tester) async {
      await pumpSignedOut(tester);
      await signIn(tester, 'user@example.com', 'wrong-password');
      expect(find.byKey(resendVerificationKey), findsNothing);
    });

    for (final (lang, action, countdown) in [
      ('uk', 'Надіслати лист ще раз', 'Надіслати ще раз можна через 60 с'),
      ('ru', 'Отправить письмо ещё раз', 'Отправить ещё раз можно через 60 с'),
      ('en', 'Send the email again', 'You can send it again in 60 s'),
    ]) {
      testWidgets('button and countdown are labelled in $lang', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpSignedOut(
          tester,
          at: '$verifyEmailPath?token=expired',
          locales: [Locale(lang)],
        );
        expect(
          tester.getSemantics(find.byKey(resendVerificationKey)),
          matchesSemantics(
            label: action,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
          ),
        );
        await tester.enterText(
          find.byKey(resendVerificationEmailKey),
          'late@example.com',
        );
        await tester.tap(find.byKey(resendVerificationKey));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(countdown), findsOneWidget);
        expect(
          tester.getSemantics(find.byKey(resendVerificationKey)),
          matchesSemantics(
            label: action,
            value: countdown,
            isButton: true,
            hasEnabledState: true,
          ),
        );
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tester.pump(resendCooldown);
        handle.dispose();
      });
    }

    testWidgets('fits a small phone at text scale 2.0', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await signUp(tester);
      await tester.ensureVisible(find.byKey(resendVerificationKey));
      await tester.tap(find.byKey(resendVerificationKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(resendCountdownKey));
      expect(tester.takeException(), isNull);
      await tester.pump(resendCooldown);
    });
  });

  group('password reset', () {
    testWidgets('a request reads the same for any email', (tester) async {
      await pumpSignedOut(tester, at: forgotPasswordPath);
      await tester.enterText(find.byKey(forgotEmailKey), 'nobody@example.com');
      await tester.tap(find.byKey(forgotSubmitKey));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Якщо акаунт з цією поштою існує, ми надіслали на неї '
          'посилання для нового пароля.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the emailed link sets a new password', (tester) async {
      await pumpSignedOut(tester, at: '$resetPasswordPath?token=good');
      await tester.enterText(find.byKey(resetPasswordKey), 'brand-new-pass');
      await tester.tap(find.byKey(resetSubmitKey));
      await tester.pumpAndSettle();
      expect(find.text('Пароль змінено. Увійдіть з новим паролем'), findsOne);
      expect(
        FakeAuthServer.bodyOf(
          server.to('/v1/auth/password/reset/confirm').single,
        ),
        {'token': 'good', 'password': 'brand-new-pass'},
      );
    });

    testWidgets('an expired link offers a new one', (tester) async {
      await pumpSignedOut(tester, at: '$resetPasswordPath?token=old');
      await tester.enterText(find.byKey(resetPasswordKey), 'brand-new-pass');
      await tester.tap(find.byKey(resetSubmitKey));
      await tester.pumpAndSettle();
      expect(find.text('Посилання недійсне або застаріло'), findsOneWidget);
      expect(find.text('Забули пароль?'), findsOneWidget);
    });
  });

  group('router guard and sign-out', () {
    testWidgets('signed out, a shell route shows sign-in only', (tester) async {
      await pumpSignedOut(tester, at: operationsPath);
      expect(find.byKey(navBarKey), findsNothing);
      expect(find.byKey(signInSubmitKey), findsOneWidget);
    });

    testWidgets('a stored session resumes on the requested route', (
      tester,
    ) async {
      await store.write('r0');
      await pumpSignedOut(tester, at: operationsPath);
      expect(find.byKey(navBarKey), findsOneWidget);
      expect(find.byKey(signInSubmitKey), findsNothing);
      expect(await store.read(), 'r2');
    });

    testWidgets('a secret store that fails leads to sign-in, not a spinner', (
      tester,
    ) async {
      await pumpApp(
        tester,
        signedIn: false,
        initialLocation: operationsPath,
        transport: fakeApiTransport(server.adapter),
        store: BrokenRefreshTokenStore(),
      );
      expect(find.byKey(signInSubmitKey), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(navBarKey), findsNothing);
    });

    testWidgets('signed in, auth routes lead to the shell', (tester) async {
      await store.write('r0');
      await pumpSignedOut(tester, at: signUpPath);
      expect(find.byKey(navBarKey), findsOneWidget);
    });

    testWidgets('sign-out clears the store, the token and the cache', (
      tester,
    ) async {
      await store.write('r0');
      await pumpSignedOut(tester, at: morePath);
      final container = containerOf(tester);
      final session = container.read(authSessionProvider);
      expect(session.accessToken, 'a2');
      // Dio's timers run on the test clock: read, then pump.
      container.read(profileProvider);
      await tester.pumpAndSettle();
      expect(
        container.read(profileProvider).value?.email.value,
        'user@example.com',
      );

      await tester.scrollUntilVisible(find.byKey(signOutKey), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(signOutKey));
      await tester.pumpAndSettle();

      final logout = server.to('/v1/auth/logout').single;
      expect(logout.headers['Authorization'], 'Bearer a2');
      expect(await store.read(), isNull);
      expect(session.accessToken, isNull);
      expect(container.read(authStateProvider), AuthState.signedOut);
      // A read rebuilds the cache; the account data is gone after it.
      container.read(profileProvider);
      await tester.pumpAndSettle();
      expect(container.read(profileProvider).value, isNull);
      expect(find.byKey(navBarKey), findsNothing);
      expect(find.byKey(signInSubmitKey), findsOneWidget);
    });

    testWidgets('a revoked session signs out on the next 401', (tester) async {
      await store.write('r0');
      await pumpSignedOut(tester, at: overviewPath);
      final container = containerOf(tester);
      // The session is revoked elsewhere: neither token works any more.
      server
        ..validRefresh = null
        ..validAccess = null;
      final session = container.read(authSessionProvider);
      Object? failure;
      session.transport
          .call((api) => api.account.getMe())
          .then<void>((_) {}, onError: (Object e) => failure = e);
      await tester.pumpAndSettle();
      expect(failure, isA<ApiProblemException>());
      expect(container.read(authStateProvider), AuthState.signedOut);
      expect(await store.read(), isNull);
      expect(find.byKey(signInSubmitKey), findsOneWidget);
    });
  });
}
