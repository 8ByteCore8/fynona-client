import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/api/api.dart';
import 'package:fynona/api/live.dart';
import 'package:fynona/app.dart';
import 'package:fynona/auth/auth.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/push/push.dart';
import 'package:fynona/shell/app_shell.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:material_ui/material_ui.dart';

import 'api_fakes.dart';
import 'event_fakes.dart';
import 'ledger_fakes.dart';

/// Pumps the whole app at a logical [size] (dpr 1) and [textScale].
///
/// The API goes to [transport]; by default a fresh [FakeLedgerServer]
/// (this build's contract, the profiles «Особистий» and «ФОП», operations,
/// categories, rules, the capital, links and imports), so no test reaches
/// the network. The chosen profile is remembered in [choices] (a fresh
/// in-memory store by default).
///
/// [signedIn] starts with an open session without asking the server; false
/// runs the real session restore against [transport] with [store] (empty by
/// default, so the app starts signed out). The refresh token and the
/// install id ([installIds]) never reach the platform's secret store in
/// tests.
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  String initialLocation = overviewPath,
  List<Locale> locales = const [Locale('uk')],
  List<Override> overrides = const [],
  ApiTransport? transport,
  bool settle = true,
  bool signedIn = true,
  RefreshTokenStore? store,
  ProfileChoiceStore? choices,
  FakeLiveEvents? events,
  InstallIdStore? installIds,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiTransportProvider.overrideWithValue(
          transport ?? fakeApiTransport(FakeLedgerServer().adapter),
        ),
        refreshTokenStoreProvider.overrideWithValue(
          store ?? MemoryRefreshTokenStore(),
        ),
        profileChoiceStoreProvider.overrideWithValue(
          choices ?? MemoryProfileChoiceStore(),
        ),
        tokenModeProvider.overrideWithValue(TokenMode.body),
        installIdStoreProvider.overrideWithValue(
          installIds ?? MemoryInstallIdStore(),
        ),
        eventStreamFactoryProvider.overrideWithValue(
          (events ?? FakeLiveEvents()).stream,
        ),
        if (signedIn)
          authStateProvider.overrideWithBuild((ref, _) => AuthState.signedIn),
        ...overrides,
      ],
      child: FynonaApp(initialLocation: initialLocation),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Window height in logical pixels.
double windowHeight(WidgetTester tester) =>
    tester.view.physicalSize.height / tester.view.devicePixelRatio;

/// Whether the bottom bar is inside the window.
bool barVisible(WidgetTester tester) =>
    tester.getRect(find.byKey(navBarKey)).top < windowHeight(tester) - 0.5;

/// Loads the bundled Inter and the Material icon font so goldens show real
/// glyphs instead of the test font's boxes.
Future<void> loadAppFonts() async {
  final inter = FontLoader('packages/fynona_ui/Inter')
    ..addFont(rootBundle.load('packages/fynona_ui/fonts/InterVariable.ttf'));
  await inter.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}
