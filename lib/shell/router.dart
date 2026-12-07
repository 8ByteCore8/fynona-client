import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth.dart';
import '../screens/account/account_screen.dart';
import '../screens/account/notifications_screen.dart';
import '../screens/account/security_screen.dart';
import '../screens/account/subscription_screen.dart';
import '../screens/account/totp_setup_screen.dart';
import '../screens/analytics_screen.dart';
import '../screens/auth/password_screens.dart';
import '../screens/auth/sign_in_screen.dart';
import '../screens/auth/sign_up_screen.dart';
import '../screens/categories/categories_screen.dart';
import '../screens/connections/connections_screen.dart';
import '../screens/exports_screen.dart';
import '../screens/imports/import_screen.dart';
import '../screens/inbox_screen.dart';
import '../screens/investments/investments_screen.dart';
import '../screens/investments/portfolio_screen.dart';
import '../screens/links/reconciliation_screen.dart';
import '../screens/links/transfers_screen.dart';
import '../screens/more_screen.dart';
import '../screens/operations/operation_detail.dart';
import '../screens/operations_screen.dart';
import '../screens/overview_screen.dart';
import '../screens/profiles/profiles_screen.dart';
import 'app_shell.dart';
import 'live_updates.dart';
import 'profile_switcher.dart';

const overviewPath = '/overview';
const operationsPath = '/operations';
const analyticsPath = '/analytics';
const morePath = '/more';

/// The query parameter of [analyticsPath] that selects a profile.
const analyticsProfileParam = 'profile';

/// Аналітика with the profile [id] selected (a `fop_limit` notification).
String analyticsProfilePath(String id) =>
    '$analyticsPath?$analyticsProfileParam=${Uri.encodeQueryComponent(id)}';

/// Screens under «Ще» (CLI-12).
const securityPath = '$morePath/security';
const totpSetupPath = '$securityPath/totp';
const accountPath = '$morePath/account';
const notificationsSettingsPath = '$morePath/notifications';

/// Сповіщення: the notification inbox (M7, D4).
const notificationsInboxPath = '$morePath/inbox';
const subscriptionPath = '$morePath/subscription';
const profilesPath = '$morePath/profiles';

/// One profile on its own screen (compact windows; CLI-13).
String profilePath(String id) => '$profilesPath/${Uri.encodeComponent(id)}';

const categoriesPath = '$morePath/categories';
const transfersPath = '$morePath/transfers';
const reconciliationPath = '$morePath/reconciliation';
const connectionsPath = '$morePath/connections';

/// One connection on its own screen (compact windows; CLI-13).
String connectionPath(String id) =>
    '$connectionsPath/${Uri.encodeComponent(id)}';

/// Інвестиції: the custody accounts of investment profiles (CLI-12).
const investmentsPath = '$morePath/investments';

/// One custody account on its own screen (compact windows; CLI-13).
String custodyAccountPath(String id) =>
    '$investmentsPath/${Uri.encodeComponent(id)}';

/// The portfolio of one investment profile on its own screen (compact
/// windows; CLI-13, DOM-75).
String portfolioPath(String profileId) =>
    '$investmentsPath/portfolio/${Uri.encodeComponent(profileId)}';

/// Вивантаження: transaction exports (API-33) and the new-export form,
/// pre-filled from its query (`ExportDraft.fromQuery`).
const exportsPath = '$morePath/exports';
const newExportPath = '$exportsPath/new';

/// The statement import (DOM-16).
const importPath = '$operationsPath/import';

/// One operation on its own screen (compact windows; CLI-13).
String operationPath(String id) => '$operationsPath/${Uri.encodeComponent(id)}';

const signInPath = '/sign-in';
const mfaPath = '/sign-in/mfa';
const signUpPath = '/sign-up';
const verifyPendingPath = '/sign-up/check-email';
const forgotPasswordPath = '/forgot-password';

/// Targets of the emailed links (`<app URL>/verify-email?token=…`,
/// `<app URL>/reset-password?token=…`); they work signed in or out.
const verifyEmailPath = '/verify-email';
const resetPasswordPath = '/reset-password';

/// Routes a signed-out user may see.
const authPaths = {
  signInPath,
  mfaPath,
  signUpPath,
  verifyPendingPath,
  forgotPasswordPath,
  verifyEmailPath,
  resetPasswordPath,
};

/// The guard (SEC-4): signed out, only [authPaths]; signed in, the shell
/// (plus the emailed link targets). While the saved session is being resumed
/// the location stays as it is, so a deep link survives a reload.
String? authRedirect(AuthState state, Uri location) {
  final path = location.path;
  final authRoute = authPaths.contains(path);
  return switch (state) {
    AuthState.unknown => null,
    AuthState.signedOut => authRoute ? null : signInPath,
    AuthState.signedIn =>
      authRoute && path != verifyEmailPath && path != resetPasswordPath
          ? overviewPath
          : null,
  };
}

/// One branch per top-level destination (CLI-10); each keeps its own stack
/// and scroll position. [auth] drives the guard ([authRedirect]).
GoRouter buildRouter({
  String initialLocation = overviewPath,
  required ValueListenable<AuthState> auth,
}) => GoRouter(
  initialLocation: initialLocation,
  refreshListenable: auth,
  redirect: (context, state) => authRedirect(auth.value, state.uri),
  routes: [
    GoRoute(
      path: signInPath,
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(path: mfaPath, builder: (context, state) => const MfaScreen()),
    GoRoute(
      path: signUpPath,
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: verifyPendingPath,
      builder: (context, state) => const VerifyPendingScreen(),
    ),
    GoRoute(
      path: forgotPasswordPath,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: verifyEmailPath,
      builder: (context, state) =>
          VerifyEmailScreen(token: state.uri.queryParameters['token']),
    ),
    GoRoute(
      path: resetPasswordPath,
      builder: (context, state) =>
          ResetPasswordScreen(token: state.uri.queryParameters['token']),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) =>
          LiveUpdates(child: AppShell(navigationShell: shell)),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: overviewPath,
              builder: (context, state) => const OverviewScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: operationsPath,
              builder: (context, state) => const OperationsScreen(),
              routes: [
                GoRoute(
                  path: 'import',
                  builder: (context, state) => const ImportScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) =>
                      OperationScreen(id: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: analyticsPath,
              builder: (context, state) => ProfileFromLink(
                profileId: state.uri.queryParameters[analyticsProfileParam],
                child: const AnalyticsScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: morePath,
              builder: (context, state) => const MoreScreen(),
              routes: [
                GoRoute(
                  path: 'security',
                  builder: (context, state) => const SecurityScreen(),
                  routes: [
                    GoRoute(
                      path: 'totp',
                      builder: (context, state) => const TotpSetupScreen(),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'account',
                  builder: (context, state) => const AccountScreen(),
                ),
                GoRoute(
                  path: 'notifications',
                  builder: (context, state) => const NotificationsScreen(),
                ),
                GoRoute(
                  path: 'inbox',
                  builder: (context, state) => const InboxScreen(),
                ),
                GoRoute(
                  path: 'subscription',
                  builder: (context, state) => const SubscriptionScreen(),
                ),
                GoRoute(
                  path: 'exports',
                  builder: (context, state) => const ExportsScreen(),
                  routes: [
                    GoRoute(
                      path: 'new',
                      builder: (context, state) => NewExportScreen(
                        draft: ExportDraft.fromQuery(state.uri.queryParameters),
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'categories',
                  builder: (context, state) => const CategoriesScreen(),
                ),
                GoRoute(
                  path: 'transfers',
                  builder: (context, state) => const TransfersScreen(),
                ),
                GoRoute(
                  path: 'reconciliation',
                  builder: (context, state) => const ReconciliationScreen(),
                ),
                GoRoute(
                  path: 'connections',
                  builder: (context, state) => const ConnectionsScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) =>
                          ConnectionScreen(id: state.pathParameters['id']!),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'investments',
                  builder: (context, state) => const InvestmentsScreen(),
                  routes: [
                    GoRoute(
                      path: 'portfolio/:id',
                      builder: (context, state) =>
                          PortfolioScreen(id: state.pathParameters['id']!),
                    ),
                    GoRoute(
                      path: ':id',
                      builder: (context, state) =>
                          CustodyAccountScreen(id: state.pathParameters['id']!),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'profiles',
                  builder: (context, state) => const ProfilesScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) =>
                          ProfileScreen(id: state.pathParameters['id']!),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
