import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('uk'),
  ];

  /// Application name.
  ///
  /// In uk, this message translates to:
  /// **'Fynona'**
  String get appTitle;

  /// Bottom bar and rail destination: home dashboard.
  ///
  /// In uk, this message translates to:
  /// **'Огляд'**
  String get navOverview;

  /// Bottom bar and rail destination: transaction list.
  ///
  /// In uk, this message translates to:
  /// **'Операції'**
  String get navOperations;

  /// Bottom bar and rail destination: charts and reports.
  ///
  /// In uk, this message translates to:
  /// **'Аналітика'**
  String get navAnalytics;

  /// Bottom bar and rail destination: everything else.
  ///
  /// In uk, this message translates to:
  /// **'Ще'**
  String get navMore;

  /// Screen-reader name of the navigation landmark.
  ///
  /// In uk, this message translates to:
  /// **'Основна навігація'**
  String get navLandmark;

  /// Profile context: the combined dashboard of every profile.
  ///
  /// In uk, this message translates to:
  /// **'Усі профілі'**
  String get profileAll;

  /// Screen-reader label of the profile switcher button.
  ///
  /// In uk, this message translates to:
  /// **'Профіль: {name}. Змінити профіль'**
  String profileSwitcherLabel(String name);

  /// Title of the profile picker sheet.
  ///
  /// In uk, this message translates to:
  /// **'Профіль'**
  String get profileSheetTitle;

  /// More: profiles section.
  ///
  /// In uk, this message translates to:
  /// **'Профілі'**
  String get moreProfiles;

  /// More: connections section.
  ///
  /// In uk, this message translates to:
  /// **'Підключення та рахунки'**
  String get moreConnections;

  /// More: categories section.
  ///
  /// In uk, this message translates to:
  /// **'Категорії та правила'**
  String get moreCategories;

  /// More: reconciliation section.
  ///
  /// In uk, this message translates to:
  /// **'Звірка'**
  String get moreReconciliation;

  /// More: investments section.
  ///
  /// In uk, this message translates to:
  /// **'Інвестиції'**
  String get moreInvestments;

  /// More: exports section.
  ///
  /// In uk, this message translates to:
  /// **'Вивантаження'**
  String get moreExports;

  /// Exports: the user has started none.
  ///
  /// In uk, this message translates to:
  /// **'Вивантажень ще немає.'**
  String get exportsEmpty;

  /// Exports: a row's title, the format and when it was started.
  ///
  /// In uk, this message translates to:
  /// **'{format} · {created}'**
  String exportRowTitle(String format, String created);

  /// Exports: title of the new-export form and its button.
  ///
  /// In uk, this message translates to:
  /// **'Нове вивантаження'**
  String get exportsNew;

  /// Button that starts an export, also on Операції.
  ///
  /// In uk, this message translates to:
  /// **'Вивантажити'**
  String get exportAction;

  /// New export: the file format.
  ///
  /// In uk, this message translates to:
  /// **'Формат'**
  String get exportFormat;

  /// New export: whose transactions.
  ///
  /// In uk, this message translates to:
  /// **'Профіль'**
  String get exportProfile;

  /// New export: every profile.
  ///
  /// In uk, this message translates to:
  /// **'Усі профілі'**
  String get exportProfileAll;

  /// New export: a format the plan does not allow; tapping it shows the plan offer.
  ///
  /// In uk, this message translates to:
  /// **'{format}: немає у вашому тарифі'**
  String exportFormatLocked(String format);

  /// Export status queued.
  ///
  /// In uk, this message translates to:
  /// **'У черзі'**
  String get exportStatusQueued;

  /// Export status running.
  ///
  /// In uk, this message translates to:
  /// **'Готуємо файл…'**
  String get exportStatusRunning;

  /// Export status succeeded with its row count.
  ///
  /// In uk, this message translates to:
  /// **'Готово, рядків: {rows}'**
  String exportStatusReady(int rows);

  /// Export failed with export.too_large.
  ///
  /// In uk, this message translates to:
  /// **'Забагато операцій: понад 50 000. Звузьте період або фільтри.'**
  String get exportTooLarge;

  /// Export failed with export.failed or an unknown reason.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося підготувати файл. Спробуйте ще раз.'**
  String get exportFailed;

  /// The export's file was purged (24 h) or its link refused.
  ///
  /// In uk, this message translates to:
  /// **'Файл більше не зберігається. Почніть нове вивантаження.'**
  String get exportGone;

  /// Notice after an export was queued.
  ///
  /// In uk, this message translates to:
  /// **'Вивантаження почато: файл з\'явиться в списку.'**
  String get exportStarted;

  /// More: subscription section.
  ///
  /// In uk, this message translates to:
  /// **'Підписка'**
  String get moreSubscription;

  /// More: security section.
  ///
  /// In uk, this message translates to:
  /// **'Безпека'**
  String get moreSecurity;

  /// More: the notification inbox entry and its screen title (M7).
  ///
  /// In uk, this message translates to:
  /// **'Сповіщення'**
  String get moreNotifications;

  /// More: notification preferences section and its screen title.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування сповіщень'**
  String get moreNotificationSettings;

  /// More: about section.
  ///
  /// In uk, this message translates to:
  /// **'Про застосунок'**
  String get moreAbout;

  /// More: appearance settings header.
  ///
  /// In uk, this message translates to:
  /// **'Вигляд'**
  String get moreAppearance;

  /// Switch: opaque chrome instead of glass.
  ///
  /// In uk, this message translates to:
  /// **'Без скла'**
  String get settingsNoGlass;

  /// Subtitle of the no-glass switch.
  ///
  /// In uk, this message translates to:
  /// **'Непрозорі панелі замість розмиття'**
  String get settingsNoGlassHint;

  /// Switch: high-contrast theme.
  ///
  /// In uk, this message translates to:
  /// **'Високий контраст'**
  String get settingsHighContrast;

  /// Message for sections that are not built yet.
  ///
  /// In uk, this message translates to:
  /// **'Незабаром'**
  String get comingSoon;

  /// Banner while the API circuit breaker is open (API-63).
  ///
  /// In uk, this message translates to:
  /// **'Немає звʼязку з сервером'**
  String get connectionLost;

  /// Title of the blocking screen when the API contract of the app is no longer supported (API-12)
  ///
  /// In uk, this message translates to:
  /// **'Застосунок застарів'**
  String get appOutdatedTitle;

  /// Body of the blocking «update the app» screen
  ///
  /// In uk, this message translates to:
  /// **'Оновіть застосунок, щоб продовжити роботу.'**
  String get appOutdatedMessage;

  /// Web only: button that reloads the page to get the new version
  ///
  /// In uk, this message translates to:
  /// **'Перезавантажити'**
  String get appOutdatedReload;

  /// Title of the blocking screen when the server runs an older contract minor (rollback or deploy)
  ///
  /// In uk, this message translates to:
  /// **'Сервіс оновлюється'**
  String get serverBehindTitle;

  /// Body of the blocking «service is updating» screen; never asks to update the app
  ///
  /// In uk, this message translates to:
  /// **'Спробуйте пізніше.'**
  String get serverBehindMessage;

  /// Button that checks the server versions again
  ///
  /// In uk, this message translates to:
  /// **'Спробувати ще раз'**
  String get serverBehindRetry;

  /// Field label: email address.
  ///
  /// In uk, this message translates to:
  /// **'Електронна пошта'**
  String get authEmail;

  /// Field label: password.
  ///
  /// In uk, this message translates to:
  /// **'Пароль'**
  String get authPassword;

  /// Field label: a new password (at least 8 characters).
  ///
  /// In uk, this message translates to:
  /// **'Новий пароль (щонайменше 8 символів)'**
  String get authNewPassword;

  /// Title of the sign-in screen.
  ///
  /// In uk, this message translates to:
  /// **'Вхід'**
  String get authSignInTitle;

  /// Button: sign in with email and password.
  ///
  /// In uk, this message translates to:
  /// **'Увійти'**
  String get authSignInAction;

  /// Title of the sign-up screen.
  ///
  /// In uk, this message translates to:
  /// **'Реєстрація'**
  String get authSignUpTitle;

  /// Button: create the account.
  ///
  /// In uk, this message translates to:
  /// **'Зареєструватися'**
  String get authSignUpAction;

  /// Link from sign-in to sign-up.
  ///
  /// In uk, this message translates to:
  /// **'Немає акаунта? Зареєструватися'**
  String get authToSignUp;

  /// Link back to the sign-in screen.
  ///
  /// In uk, this message translates to:
  /// **'Уже маєте акаунт? Увійти'**
  String get authToSignIn;

  /// Button back to the sign-in screen.
  ///
  /// In uk, this message translates to:
  /// **'До входу'**
  String get authBackToSignIn;

  /// Link to the password reset request.
  ///
  /// In uk, this message translates to:
  /// **'Забули пароль?'**
  String get authForgotPassword;

  /// Button: sign in with a passkey (web).
  ///
  /// In uk, this message translates to:
  /// **'Увійти з ключем доступу'**
  String get authPasskeySignIn;

  /// Button: sign in with Apple; disabled with authSoon while the server has it off.
  ///
  /// In uk, this message translates to:
  /// **'Увійти через Apple'**
  String get authAppleSignIn;

  /// Button: sign in with Google; disabled with authSoon while the server has it off.
  ///
  /// In uk, this message translates to:
  /// **'Увійти через Google'**
  String get authGoogleSignIn;

  /// Hint on a sign-in button that is not available yet.
  ///
  /// In uk, this message translates to:
  /// **'Скоро'**
  String get authSoon;

  /// Error: the passkey sign-in was cancelled or refused.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося увійти з ключем доступу'**
  String get authPasskeyFailed;

  /// Error: wrong email or password; the same text whether or not the email exists.
  ///
  /// In uk, this message translates to:
  /// **'Неправильна пошта або пароль'**
  String get authInvalidCredentials;

  /// Error: the email address is not confirmed yet.
  ///
  /// In uk, this message translates to:
  /// **'Спершу підтвердіть пошту за посиланням з листа'**
  String get authEmailUnverified;

  /// Error: the account is blocked.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт заблоковано. Зверніться до підтримки'**
  String get authAccountBlocked;

  /// Error: too many attempts, wait and retry.
  ///
  /// In uk, this message translates to:
  /// **'Забагато спроб. Спробуйте пізніше'**
  String get authRateLimited;

  /// Error: no connection to the server.
  ///
  /// In uk, this message translates to:
  /// **'Немає звʼязку з сервером. Спробуйте ще раз'**
  String get authNetworkError;

  /// Error: anything else.
  ///
  /// In uk, this message translates to:
  /// **'Щось пішло не так. Спробуйте ще раз'**
  String get authUnknownError;

  /// Validation: not an email address.
  ///
  /// In uk, this message translates to:
  /// **'Введіть адресу пошти'**
  String get authEmailInvalid;

  /// Validation: empty password.
  ///
  /// In uk, this message translates to:
  /// **'Введіть пароль'**
  String get authPasswordRequired;

  /// Validation: password under 8 characters.
  ///
  /// In uk, this message translates to:
  /// **'Щонайменше 8 символів'**
  String get authPasswordTooShort;

  /// Title: the confirmation email is on its way.
  ///
  /// In uk, this message translates to:
  /// **'Перевірте пошту'**
  String get authVerifyPendingTitle;

  /// Body after sign-up; the same text whether or not the email was already registered or invited.
  ///
  /// In uk, this message translates to:
  /// **'Ми надіслали лист на {email}: у ньому наступний крок реєстрації.'**
  String authVerifyPendingMessage(String email);

  /// After sign-up: in invitation-only mode the email explains it; the client never knows or shows the mode.
  ///
  /// In uk, this message translates to:
  /// **'Якщо реєстрація тут лише за запрошеннями, лист пояснить, що робити далі.'**
  String get authVerifyPendingInvite;

  /// Hint under «check your email»: the user checks spam or asks for the email again.
  ///
  /// In uk, this message translates to:
  /// **'Листа немає? Перевірте вхідні та теку «Спам» або надішліть лист ще раз.'**
  String get authVerifyPendingHint;

  /// Button: ask the server to send the email confirmation letter again.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати лист ще раз'**
  String get authResendAction;

  /// Countdown under the disabled resend button: seconds until the letter can be sent again.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати ще раз можна через {seconds} с'**
  String authResendCountdown(int seconds);

  /// Neutral confirmation after a resend; never says whether the account exists.
  ///
  /// In uk, this message translates to:
  /// **'Якщо цю адресу ще треба підтвердити, ми надіслали на неї новий лист. Попередні посилання більше не діють.'**
  String get authResendSent;

  /// Button: back to the sign-up form to register again.
  ///
  /// In uk, this message translates to:
  /// **'Зареєструватися ще раз'**
  String get authSignUpAgain;

  /// Title of the email confirmation screen.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердження пошти'**
  String get authVerifyTitle;

  /// Message: the email is confirmed.
  ///
  /// In uk, this message translates to:
  /// **'Пошту підтверджено. Тепер можна увійти'**
  String get authVerifyDone;

  /// Error: the emailed link is used, expired or wrong.
  ///
  /// In uk, this message translates to:
  /// **'Посилання недійсне або застаріло'**
  String get authLinkInvalid;

  /// Title of the password reset request screen.
  ///
  /// In uk, this message translates to:
  /// **'Відновлення пароля'**
  String get authForgotTitle;

  /// Button: email a password reset link.
  ///
  /// In uk, this message translates to:
  /// **'Надіслати посилання'**
  String get authForgotSend;

  /// Message after a reset request; the same text whether or not the email exists.
  ///
  /// In uk, this message translates to:
  /// **'Якщо акаунт з цією поштою існує, ми надіслали на неї посилання для нового пароля.'**
  String get authForgotSent;

  /// Title of the new password screen.
  ///
  /// In uk, this message translates to:
  /// **'Новий пароль'**
  String get authResetTitle;

  /// Button: save the new password.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти пароль'**
  String get authResetAction;

  /// Message: the password is changed.
  ///
  /// In uk, this message translates to:
  /// **'Пароль змінено. Увійдіть з новим паролем'**
  String get authResetDone;

  /// Title of the second-factor screen.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердження входу'**
  String get authMfaTitle;

  /// Field label: six-digit code from the authenticator app.
  ///
  /// In uk, this message translates to:
  /// **'Код із застосунку автентифікації'**
  String get authMfaCode;

  /// Field label: a recovery code.
  ///
  /// In uk, this message translates to:
  /// **'Резервний код'**
  String get authMfaRecoveryCode;

  /// Link: enter a recovery code instead.
  ///
  /// In uk, this message translates to:
  /// **'Використати резервний код'**
  String get authMfaUseRecovery;

  /// Link: enter an authenticator code instead.
  ///
  /// In uk, this message translates to:
  /// **'Використати код із застосунку'**
  String get authMfaUseCode;

  /// Validation: the code is not six digits.
  ///
  /// In uk, this message translates to:
  /// **'Введіть 6 цифр'**
  String get authMfaCodeInvalid;

  /// Error: wrong or used code.
  ///
  /// In uk, this message translates to:
  /// **'Неправильний код'**
  String get authMfaInvalid;

  /// Error: the second-factor step expired; sign in again.
  ///
  /// In uk, this message translates to:
  /// **'Час вийшов. Увійдіть ще раз'**
  String get authMfaExpired;

  /// Button: confirm the code.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердити'**
  String get authMfaAction;

  /// Screen-reader label while the saved session is resumed.
  ///
  /// In uk, this message translates to:
  /// **'Відновлення сесії'**
  String get authLoading;

  /// Button: sign out on this device.
  ///
  /// In uk, this message translates to:
  /// **'Вийти'**
  String get authSignOut;

  /// Account and security screens: moreAccount.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт'**
  String get moreAccount;

  /// Account and security screens: commonCancel.
  ///
  /// In uk, this message translates to:
  /// **'Скасувати'**
  String get commonCancel;

  /// Account and security screens: commonClose.
  ///
  /// In uk, this message translates to:
  /// **'Закрити'**
  String get commonClose;

  /// Account and security screens: commonConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердити'**
  String get commonConfirm;

  /// Account and security screens: commonCopied.
  ///
  /// In uk, this message translates to:
  /// **'Скопійовано'**
  String get commonCopied;

  /// Account and security screens: commonCopy.
  ///
  /// In uk, this message translates to:
  /// **'Копіювати'**
  String get commonCopy;

  /// Account and security screens: commonDelete.
  ///
  /// In uk, this message translates to:
  /// **'Видалити'**
  String get commonDelete;

  /// Account and security screens: commonDone.
  ///
  /// In uk, this message translates to:
  /// **'Готово'**
  String get commonDone;

  /// Account and security screens: commonRetry.
  ///
  /// In uk, this message translates to:
  /// **'Повторити'**
  String get commonRetry;

  /// Account and security screens: commonSave.
  ///
  /// In uk, this message translates to:
  /// **'Зберегти'**
  String get commonSave;

  /// File name or path of a saved file.
  ///
  /// In uk, this message translates to:
  /// **'Збережено: {where}'**
  String commonSavedTo(String where);

  /// Account and security screens: commonSaveFailed.
  ///
  /// In uk, this message translates to:
  /// **'Не вдалося зберегти файл'**
  String get commonSaveFailed;

  /// Account and security screens: securitySessions.
  ///
  /// In uk, this message translates to:
  /// **'Сесії'**
  String get securitySessions;

  /// Account and security screens: securitySessionThisDevice.
  ///
  /// In uk, this message translates to:
  /// **'Цей пристрій'**
  String get securitySessionThisDevice;

  /// Account and security screens: securitySessionUnknownDevice.
  ///
  /// In uk, this message translates to:
  /// **'Невідомий пристрій'**
  String get securitySessionUnknownDevice;

  /// Date and time of the session's last use.
  ///
  /// In uk, this message translates to:
  /// **'востаннє {date}'**
  String securitySessionLastUsed(String date);

  /// Account and security screens: securitySessionRevoke.
  ///
  /// In uk, this message translates to:
  /// **'Завершити сесію'**
  String get securitySessionRevoke;

  /// Account and security screens: securitySessionsRevokeOthers.
  ///
  /// In uk, this message translates to:
  /// **'Вийти на інших пристроях'**
  String get securitySessionsRevokeOthers;

  /// Account and security screens: securitySessionsRevokeOthersConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Завершити всі сесії, крім цієї? На інших пристроях доведеться увійти знову.'**
  String get securitySessionsRevokeOthersConfirm;

  /// Account and security screens: securityTotp.
  ///
  /// In uk, this message translates to:
  /// **'Двофакторна автентифікація'**
  String get securityTotp;

  /// Account and security screens: securityTotpOff.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнено'**
  String get securityTotpOff;

  /// Account and security screens: securityTotpOffHint.
  ///
  /// In uk, this message translates to:
  /// **'Код із застосунку-автентифікатора під час входу'**
  String get securityTotpOffHint;

  /// Account and security screens: securityTotpOn.
  ///
  /// In uk, this message translates to:
  /// **'Увімкнено'**
  String get securityTotpOn;

  /// Unused recovery codes.
  ///
  /// In uk, this message translates to:
  /// **'Резервних кодів залишилось: {count}'**
  String securityRecoveryCodesLeft(int count);

  /// Account and security screens: securityTotpEnable.
  ///
  /// In uk, this message translates to:
  /// **'Увімкнути'**
  String get securityTotpEnable;

  /// Account and security screens: securityTotpDisable.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнути 2FA'**
  String get securityTotpDisable;

  /// Account and security screens: securityTotpDisableConfirm.
  ///
  /// In uk, this message translates to:
  /// **'Вхід знову буде лише за паролем. Підтвердіть кодом із застосунку або паролем.'**
  String get securityTotpDisableConfirm;

  /// Account and security screens: securityTotpOrPassword.
  ///
  /// In uk, this message translates to:
  /// **'Або пароль'**
  String get securityTotpOrPassword;

  /// Account and security screens: securityTotpRegenerate.
  ///
  /// In uk, this message translates to:
  /// **'Нові резервні коди'**
  String get securityTotpRegenerate;

  /// Account and security screens: securityTotpRegenerateHint.
  ///
  /// In uk, this message translates to:
  /// **'Старі коди перестануть діяти. Введіть код із застосунку.'**
  String get securityTotpRegenerateHint;

  /// Account and security screens: securityTotpCode.
  ///
  /// In uk, this message translates to:
  /// **'Код із застосунку'**
  String get securityTotpCode;

  /// Account and security screens: securityTotpCodeInvalid.
  ///
  /// In uk, this message translates to:
  /// **'Шість цифр'**
  String get securityTotpCodeInvalid;

  /// Account and security screens: securityPasskeys.
  ///
  /// In uk, this message translates to:
  /// **'Ключі доступу'**
  String get securityPasskeys;

  /// Account and security screens: securityPasskeysEmpty.
  ///
  /// In uk, this message translates to:
  /// **'Ключів доступу ще немає'**
  String get securityPasskeysEmpty;

  /// Account and security screens: securityPasskeyAdd.
  ///
  /// In uk, this message translates to:
  /// **'Додати ключ доступу'**
  String get securityPasskeyAdd;

  /// Account and security screens: securityPasskeyName.
  ///
  /// In uk, this message translates to:
  /// **'Назва, наприклад MacBook'**
  String get securityPasskeyName;

  /// When the passkey was added.
  ///
  /// In uk, this message translates to:
  /// **'Додано {date}'**
  String securityPasskeyCreated(String date);

  /// Name of the passkey.
  ///
  /// In uk, this message translates to:
  /// **'Видалити ключ доступу «{name}»? Увійти з ним більше не вийде.'**
  String securityPasskeyDeleteConfirm(String name);

  /// Account and security screens: totpSetupTitle.
  ///
  /// In uk, this message translates to:
  /// **'Увімкнення 2FA'**
  String get totpSetupTitle;

  /// Account and security screens: totpSetupScan.
  ///
  /// In uk, this message translates to:
  /// **'Відскануйте QR-код застосунком-автентифікатором або введіть ключ вручну, потім введіть код, який він покаже.'**
  String get totpSetupScan;

  /// Account and security screens: totpSetupQrLabel.
  ///
  /// In uk, this message translates to:
  /// **'QR-код для застосунку-автентифікатора'**
  String get totpSetupQrLabel;

  /// Account and security screens: totpSetupManualKey.
  ///
  /// In uk, this message translates to:
  /// **'Ключ для введення вручну'**
  String get totpSetupManualKey;

  /// Account and security screens: recoveryCodesTitle.
  ///
  /// In uk, this message translates to:
  /// **'Резервні коди'**
  String get recoveryCodesTitle;

  /// Account and security screens: recoveryCodesHint.
  ///
  /// In uk, this message translates to:
  /// **'Збережіть ці коди в надійному місці: кожен один раз відкриває вхід без телефона. Більше їх не буде показано.'**
  String get recoveryCodesHint;

  /// Account and security screens: accountProfile.
  ///
  /// In uk, this message translates to:
  /// **'Профіль'**
  String get accountProfile;

  /// Account and security screens: accountDisplayName.
  ///
  /// In uk, this message translates to:
  /// **'Ім\'я'**
  String get accountDisplayName;

  /// Account and security screens: accountLocale.
  ///
  /// In uk, this message translates to:
  /// **'Мова'**
  String get accountLocale;

  /// Account and security screens: accountCurrency.
  ///
  /// In uk, this message translates to:
  /// **'Валюта підсумків'**
  String get accountCurrency;

  /// Account and security screens: accountCurrencyInvalid.
  ///
  /// In uk, this message translates to:
  /// **'Код валюти з трьох латинських літер, наприклад UAH'**
  String get accountCurrencyInvalid;

  /// Account and security screens: accountSaved.
  ///
  /// In uk, this message translates to:
  /// **'Збережено'**
  String get accountSaved;

  /// Account and security screens: accountConflict.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт змінено в іншому місці. Дані оновлено — внесіть зміни ще раз.'**
  String get accountConflict;

  /// Account and security screens: accountEmail.
  ///
  /// In uk, this message translates to:
  /// **'Пошта'**
  String get accountEmail;

  /// The new address awaiting its link.
  ///
  /// In uk, this message translates to:
  /// **'Очікує підтвердження: {email}. Відкрийте посилання з листа.'**
  String accountEmailPending(String email);

  /// Account and security screens: accountEmailChange.
  ///
  /// In uk, this message translates to:
  /// **'Змінити пошту'**
  String get accountEmailChange;

  /// Account and security screens: accountEmailNew.
  ///
  /// In uk, this message translates to:
  /// **'Нова пошта'**
  String get accountEmailNew;

  /// Account and security screens: accountReauthHint.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердіть, що це ви: пароль і, якщо 2FA увімкнено, код або резервний код.'**
  String get accountReauthHint;

  /// Account and security screens: accountReauthCode.
  ///
  /// In uk, this message translates to:
  /// **'Код 2FA або резервний код'**
  String get accountReauthCode;

  /// Account and security screens: accountExport.
  ///
  /// In uk, this message translates to:
  /// **'Експорт даних'**
  String get accountExport;

  /// Account and security screens: accountExportHint.
  ///
  /// In uk, this message translates to:
  /// **'Архів усіх ваших даних у форматі JSON.'**
  String get accountExportHint;

  /// Account and security screens: accountExportStart.
  ///
  /// In uk, this message translates to:
  /// **'Почати експорт'**
  String get accountExportStart;

  /// Account and security screens: accountExportPending.
  ///
  /// In uk, this message translates to:
  /// **'Готуємо архів…'**
  String get accountExportPending;

  /// Account and security screens: accountExportReady.
  ///
  /// In uk, this message translates to:
  /// **'Архів готовий'**
  String get accountExportReady;

  /// When the download link expires.
  ///
  /// In uk, this message translates to:
  /// **'Архів готовий, доступний до {date}'**
  String accountExportReadyUntil(String date);

  /// Account and security screens: accountExportDownload.
  ///
  /// In uk, this message translates to:
  /// **'Завантажити'**
  String get accountExportDownload;

  /// Account and security screens: accountExportFailed.
  ///
  /// In uk, this message translates to:
  /// **'Експорт не вдався. Спробуйте ще раз.'**
  String get accountExportFailed;

  /// Account and security screens: accountExportExpired.
  ///
  /// In uk, this message translates to:
  /// **'Архів більше недоступний. Почніть новий експорт.'**
  String get accountExportExpired;

  /// Account and security screens: accountDanger.
  ///
  /// In uk, this message translates to:
  /// **'Видалення акаунта'**
  String get accountDanger;

  /// Account and security screens: accountDelete.
  ///
  /// In uk, this message translates to:
  /// **'Видалити акаунт'**
  String get accountDelete;

  /// Account and security screens: accountDeleteWarning.
  ///
  /// In uk, this message translates to:
  /// **'Акаунт і всі дані буде видалено назавжди. Цю дію не можна скасувати.'**
  String get accountDeleteWarning;

  /// The account's email address.
  ///
  /// In uk, this message translates to:
  /// **'Щоб підтвердити, введіть {email}'**
  String accountDeleteType(String email);

  /// Account and security screens: languageUk.
  ///
  /// In uk, this message translates to:
  /// **'Українська'**
  String get languageUk;

  /// Account and security screens: languageRu.
  ///
  /// In uk, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// Account and security screens: languageEn.
  ///
  /// In uk, this message translates to:
  /// **'English'**
  String get languageEn;

  /// Name of the current plan.
  ///
  /// In uk, this message translates to:
  /// **'Тариф: {name}'**
  String subscriptionPlan(String name);

  /// Account and security screens: subscriptionEntitlements.
  ///
  /// In uk, this message translates to:
  /// **'Що входить'**
  String get subscriptionEntitlements;

  /// Account and security screens: entitlementProfilesMax.
  ///
  /// In uk, this message translates to:
  /// **'Профілі'**
  String get entitlementProfilesMax;

  /// Account and security screens: entitlementConnectionsMax.
  ///
  /// In uk, this message translates to:
  /// **'Підключення'**
  String get entitlementConnectionsMax;

  /// Account and security screens: entitlementConnectorsBusiness.
  ///
  /// In uk, this message translates to:
  /// **'Бізнес-підключення'**
  String get entitlementConnectorsBusiness;

  /// Account and security screens: entitlementHistoryMonths.
  ///
  /// In uk, this message translates to:
  /// **'Історія, місяців'**
  String get entitlementHistoryMonths;

  /// Account and security screens: entitlementSyncMinInterval.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізація не частіше ніж'**
  String get entitlementSyncMinInterval;

  /// Account and security screens: entitlementExports.
  ///
  /// In uk, this message translates to:
  /// **'Формати вивантаження'**
  String get entitlementExports;

  /// Account and security screens: entitlementAiAnalyses.
  ///
  /// In uk, this message translates to:
  /// **'AI-аналізи на місяць'**
  String get entitlementAiAnalyses;

  /// Account and security screens: entitlementInvestmentsRebalance.
  ///
  /// In uk, this message translates to:
  /// **'Ребалансування портфеля'**
  String get entitlementInvestmentsRebalance;

  /// Account and security screens: entitlementUnlimited.
  ///
  /// In uk, this message translates to:
  /// **'Без обмежень'**
  String get entitlementUnlimited;

  /// Account and security screens: entitlementYes.
  ///
  /// In uk, this message translates to:
  /// **'Так'**
  String get entitlementYes;

  /// Account and security screens: entitlementNo.
  ///
  /// In uk, this message translates to:
  /// **'Ні'**
  String get entitlementNo;

  /// Minutes.
  ///
  /// In uk, this message translates to:
  /// **'{count} хв'**
  String entitlementMinutes(int count);

  /// Account and security screens: planOfferTitle.
  ///
  /// In uk, this message translates to:
  /// **'Ліміт тарифу вичерпано'**
  String get planOfferTitle;

  /// Display name of the exceeded entitlement.
  ///
  /// In uk, this message translates to:
  /// **'«{entitlement}» на вашому тарифі вичерпано. Більше дають тарифи нижче.'**
  String planOfferMessage(String entitlement);

  /// Account and security screens: planOfferMessageUnknown.
  ///
  /// In uk, this message translates to:
  /// **'Ця дія не входить у ваш тариф.'**
  String get planOfferMessageUnknown;

  /// Account and security screens: planOfferSeePlans.
  ///
  /// In uk, this message translates to:
  /// **'Мій тариф'**
  String get planOfferSeePlans;

  /// Action of a create dialog.
  ///
  /// In uk, this message translates to:
  /// **'Створити'**
  String get commonCreate;

  /// Menu action: rename a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'Перейменувати'**
  String get commonRename;

  /// Menu action: archive a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'В архів'**
  String get commonArchive;

  /// Menu action: unarchive a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'Повернути з архіву'**
  String get commonUnarchive;

  /// Badge of an archived profile or account.
  ///
  /// In uk, this message translates to:
  /// **'В архіві'**
  String get commonArchived;

  /// Name field of a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'Назва'**
  String get commonName;

  /// Validation: the name is empty.
  ///
  /// In uk, this message translates to:
  /// **'Вкажіть назву'**
  String get commonNameRequired;

  /// Tooltip and screen-reader label of the actions menu of a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'Дії: {name}'**
  String commonActions(String name);

  /// 412 precondition.failed on a profile or account.
  ///
  /// In uk, this message translates to:
  /// **'Дані змінено в іншому місці. Показано нову версію — повторіть дію.'**
  String get commonConflict;

  /// 402 entitlement.exceeded inside a dialog.
  ///
  /// In uk, this message translates to:
  /// **'Ліміт вашого тарифу вичерпано'**
  String get commonPlanLimit;

  /// Profiles screen: no profiles.
  ///
  /// In uk, this message translates to:
  /// **'Профілів ще немає'**
  String get profilesEmpty;

  /// Profiles screen, wide layout: detail pane with no profile chosen.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть профіль зі списку'**
  String get profilesSelectHint;

  /// Profiles screen: create a profile.
  ///
  /// In uk, this message translates to:
  /// **'Новий профіль'**
  String get profileCreate;

  /// Create profile dialog: template field.
  ///
  /// In uk, this message translates to:
  /// **'Шаблон'**
  String get profileTemplate;

  /// Profile template personal.
  ///
  /// In uk, this message translates to:
  /// **'Особистий'**
  String get templatePersonal;

  /// Profile template fop (sole proprietor).
  ///
  /// In uk, this message translates to:
  /// **'ФОП'**
  String get templateFop;

  /// Profile template tov (limited company).
  ///
  /// In uk, this message translates to:
  /// **'ТОВ'**
  String get templateTov;

  /// Profile template investment.
  ///
  /// In uk, this message translates to:
  /// **'Інвестиції'**
  String get templateInvestment;

  /// Profile subtitle: template and base currency.
  ///
  /// In uk, this message translates to:
  /// **'{template} · {currency}'**
  String profileSummary(String template, String currency);

  /// Confirmation of a profile deletion.
  ///
  /// In uk, this message translates to:
  /// **'Видалити профіль «{name}» з усіма рахунками, операціями й режимами? Цю дію не можна скасувати.'**
  String profileDeleteConfirm(String name);

  /// Profile details: regime history section.
  ///
  /// In uk, this message translates to:
  /// **'Податковий режим'**
  String get regimesTitle;

  /// Profile details: no regime yet.
  ///
  /// In uk, this message translates to:
  /// **'Режим ще не задано'**
  String get regimesEmpty;

  /// Profile details: add a regime from a date.
  ///
  /// In uk, this message translates to:
  /// **'Змінити режим з дати'**
  String get regimeChange;

  /// Regime dialog: regime field.
  ///
  /// In uk, this message translates to:
  /// **'Режим'**
  String get regimeField;

  /// Regime dialog: VAT payer switch.
  ///
  /// In uk, this message translates to:
  /// **'Платник ПДВ'**
  String get regimeVatPayer;

  /// Regime dialog: start date field.
  ///
  /// In uk, this message translates to:
  /// **'Діє з (РРРР-ММ-ДД)'**
  String get regimeFrom;

  /// Regime dialog: open the calendar.
  ///
  /// In uk, this message translates to:
  /// **'Обрати дату'**
  String get regimePickDate;

  /// Validation: the start date is not a date.
  ///
  /// In uk, this message translates to:
  /// **'Дата у форматі РРРР-ММ-ДД'**
  String get regimeDateInvalid;

  /// A closed regime interval.
  ///
  /// In uk, this message translates to:
  /// **'{from} — {to}'**
  String regimeInterval(String from, String to);

  /// The current, open regime interval.
  ///
  /// In uk, this message translates to:
  /// **'з {from}'**
  String regimeOpen(String from);

  /// Regime row: VAT payer.
  ///
  /// In uk, this message translates to:
  /// **'платник ПДВ'**
  String get regimeVatYes;

  /// Regime row: not a VAT payer.
  ///
  /// In uk, this message translates to:
  /// **'без ПДВ'**
  String get regimeVatNo;

  /// Regime fop_g1.
  ///
  /// In uk, this message translates to:
  /// **'ФОП, 1 група'**
  String get regimeFopG1;

  /// Regime fop_g2.
  ///
  /// In uk, this message translates to:
  /// **'ФОП, 2 група'**
  String get regimeFopG2;

  /// Regime fop_g3.
  ///
  /// In uk, this message translates to:
  /// **'ФОП, 3 група'**
  String get regimeFopG3;

  /// Regime fop_g4.
  ///
  /// In uk, this message translates to:
  /// **'ФОП, 4 група'**
  String get regimeFopG4;

  /// Regime fop_general.
  ///
  /// In uk, this message translates to:
  /// **'ФОП, загальна система'**
  String get regimeFopGeneral;

  /// Regime tov_g3.
  ///
  /// In uk, this message translates to:
  /// **'ТОВ, 3 група'**
  String get regimeTovG3;

  /// Regime tov_general.
  ///
  /// In uk, this message translates to:
  /// **'ТОВ, загальна система'**
  String get regimeTovGeneral;

  /// Profile details: money accounts section.
  ///
  /// In uk, this message translates to:
  /// **'Рахунки'**
  String get accountsTitle;

  /// Profile details: no accounts.
  ///
  /// In uk, this message translates to:
  /// **'Рахунків ще немає'**
  String get accountsEmpty;

  /// Profile details: create a manual account.
  ///
  /// In uk, this message translates to:
  /// **'Новий рахунок'**
  String get moneyAccountCreate;

  /// Create account dialog: kind field.
  ///
  /// In uk, this message translates to:
  /// **'Тип'**
  String get moneyAccountKind;

  /// Account kind bank.
  ///
  /// In uk, this message translates to:
  /// **'Банківський рахунок'**
  String get kindBank;

  /// Account kind card.
  ///
  /// In uk, this message translates to:
  /// **'Картка'**
  String get kindCard;

  /// Account kind cash.
  ///
  /// In uk, this message translates to:
  /// **'Готівка'**
  String get kindCash;

  /// Account kind broker_cash.
  ///
  /// In uk, this message translates to:
  /// **'Брокерський рахунок'**
  String get kindBrokerCash;

  /// Account kind wallet.
  ///
  /// In uk, this message translates to:
  /// **'Гаманець'**
  String get kindWallet;

  /// Create account dialog: currency field.
  ///
  /// In uk, this message translates to:
  /// **'Валюта'**
  String get moneyAccountCurrency;

  /// Validation: the currency code.
  ///
  /// In uk, this message translates to:
  /// **'Код валюти: 2–16 великих латинських літер або цифр'**
  String get moneyAccountCurrencyInvalid;

  /// Create account dialog: opening balance field.
  ///
  /// In uk, this message translates to:
  /// **'Початковий залишок (необов’язково)'**
  String get moneyAccountOpening;

  /// Validation: the opening balance is not a decimal.
  ///
  /// In uk, this message translates to:
  /// **'Число, наприклад 1250.50'**
  String get moneyAccountOpeningInvalid;

  /// Confirmation of an account deletion.
  ///
  /// In uk, this message translates to:
  /// **'Видалити рахунок «{name}» з усіма його операціями? Цю дію не можна скасувати.'**
  String moneyAccountDeleteConfirm(String name);

  /// Screen-reader label of an account balance.
  ///
  /// In uk, this message translates to:
  /// **'Залишок: {balance}'**
  String moneyAccountBalanceLabel(String balance);

  /// Create account dialog: further currencies besides the primary one.
  ///
  /// In uk, this message translates to:
  /// **'Інші валюти рахунку'**
  String get moneyAccountMoreCurrencies;

  /// Account menu and dialog: the currency set of a manual account.
  ///
  /// In uk, this message translates to:
  /// **'Валюти'**
  String get moneyAccountCurrencies;

  /// Currency set dialog: the primary currency cannot be removed.
  ///
  /// In uk, this message translates to:
  /// **'Основна валюта {currency} лишається завжди'**
  String moneyAccountPrimaryCurrency(String currency);

  /// 409 account.commodity_in_use: a removed currency has operations on the account.
  ///
  /// In uk, this message translates to:
  /// **'Цю валюту не можна прибрати: на рахунку є операції в ній.'**
  String get moneyAccountCommodityInUse;

  /// Account menu and dialog: exchange between two currencies of one account.
  ///
  /// In uk, this message translates to:
  /// **'Обмін валют'**
  String get moneyAccountExchange;

  /// Exchange dialog: the currency that leaves the account.
  ///
  /// In uk, this message translates to:
  /// **'Віддаю'**
  String get exchangeFromCurrency;

  /// Exchange dialog: the amount that leaves the account.
  ///
  /// In uk, this message translates to:
  /// **'Сума списання'**
  String get exchangeFromAmount;

  /// Exchange dialog: the currency that arrives on the account.
  ///
  /// In uk, this message translates to:
  /// **'Отримую'**
  String get exchangeToCurrency;

  /// Exchange dialog: the amount that arrives on the account.
  ///
  /// In uk, this message translates to:
  /// **'Сума зарахування'**
  String get exchangeToAmount;

  /// Exchange dialog validation: both currencies are the same.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть дві різні валюти'**
  String get exchangeSameCurrency;

  /// Filter row above the operations list when no filter is set.
  ///
  /// In uk, this message translates to:
  /// **'Усі операції · Фільтри'**
  String get operationsFilterNone;

  /// Filter row above the operations list with the number of set filters.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, one{{count} фільтр} few{{count} фільтри} many{{count} фільтрів} other{{count} фільтра}}'**
  String operationsFilterCount(int count);

  /// Title of the operations filter sheet.
  ///
  /// In uk, this message translates to:
  /// **'Фільтри'**
  String get operationsFilters;

  /// Filter choice that does not filter.
  ///
  /// In uk, this message translates to:
  /// **'Усі'**
  String get operationsFilterAny;

  /// Date range filter.
  ///
  /// In uk, this message translates to:
  /// **'Дати'**
  String get operationsFilterDates;

  /// Chosen date range of the filter.
  ///
  /// In uk, this message translates to:
  /// **'{from} — {to}'**
  String operationsFilterInterval(String from, String to);

  /// Clears the date range filter.
  ///
  /// In uk, this message translates to:
  /// **'Прибрати дати'**
  String get operationsFilterClearDates;

  /// Clears every filter in the sheet.
  ///
  /// In uk, this message translates to:
  /// **'Скинути'**
  String get operationsFilterReset;

  /// Applies the filters.
  ///
  /// In uk, this message translates to:
  /// **'Застосувати'**
  String get operationsFilterApply;

  /// Detail pane before an operation is chosen.
  ///
  /// In uk, this message translates to:
  /// **'Виберіть операцію'**
  String get operationsSelectHint;

  /// Empty operations list.
  ///
  /// In uk, this message translates to:
  /// **'Операцій немає'**
  String get operationsEmpty;

  /// Creates a manual operation.
  ///
  /// In uk, this message translates to:
  /// **'Нова операція'**
  String get operationCreate;

  /// Edits a manual operation.
  ///
  /// In uk, this message translates to:
  /// **'Редагувати'**
  String get operationEdit;

  /// Title of the operation screen.
  ///
  /// In uk, this message translates to:
  /// **'Операція'**
  String get operationTitle;

  /// A pending operation.
  ///
  /// In uk, this message translates to:
  /// **'Очікує'**
  String get operationPending;

  /// A field without a value.
  ///
  /// In uk, this message translates to:
  /// **'—'**
  String get operationNoValue;

  /// Screen-reader label of an operation amount.
  ///
  /// In uk, this message translates to:
  /// **'Сума: {amount}'**
  String operationAmountLabel(String amount);

  /// Money account of an operation.
  ///
  /// In uk, this message translates to:
  /// **'Рахунок'**
  String get operationAccount;

  /// No manual account chosen.
  ///
  /// In uk, this message translates to:
  /// **'Виберіть рахунок'**
  String get operationAccountRequired;

  /// Category of an operation.
  ///
  /// In uk, this message translates to:
  /// **'Категорія'**
  String get operationCategory;

  /// No category chosen: the server categorises.
  ///
  /// In uk, this message translates to:
  /// **'За правилами'**
  String get operationCategoryAuto;

  /// Counterparty of an operation.
  ///
  /// In uk, this message translates to:
  /// **'Контрагент'**
  String get operationCounterparty;

  /// Description of an operation.
  ///
  /// In uk, this message translates to:
  /// **'Опис'**
  String get operationDescription;

  /// Note of an operation.
  ///
  /// In uk, this message translates to:
  /// **'Нотатка'**
  String get operationNote;

  /// Where an operation came from.
  ///
  /// In uk, this message translates to:
  /// **'Джерело'**
  String get operationSource;

  /// Source of a manual operation.
  ///
  /// In uk, this message translates to:
  /// **'Ручне введення'**
  String get operationSourceManual;

  /// Kind of an operation or category.
  ///
  /// In uk, this message translates to:
  /// **'Вид'**
  String get operationKind;

  /// Amount field.
  ///
  /// In uk, this message translates to:
  /// **'Сума'**
  String get operationAmount;

  /// Amount is not a positive decimal.
  ///
  /// In uk, this message translates to:
  /// **'Додатне число, наприклад 120.50'**
  String get operationAmountInvalid;

  /// Date field.
  ///
  /// In uk, this message translates to:
  /// **'Дата (РРРР-ММ-ДД)'**
  String get operationDate;

  /// Confirms deleting a manual operation.
  ///
  /// In uk, this message translates to:
  /// **'Видалити операцію? Це не можна скасувати.'**
  String get operationDeleteConfirm;

  /// Hint under an operation that cannot be edited.
  ///
  /// In uk, this message translates to:
  /// **'Суму операції з підключення змінити не можна; доступні категорія та нотатка.'**
  String get operationReadOnlyHint;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Дохід'**
  String get operationKindIncome;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Витрата'**
  String get operationKindExpense;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Переказ'**
  String get operationKindTransfer;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Угода'**
  String get operationKindTrade;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Комісія'**
  String get operationKindFee;

  /// Operation kind.
  ///
  /// In uk, this message translates to:
  /// **'Коригування'**
  String get operationKindAdjustment;

  /// Category chosen by the user.
  ///
  /// In uk, this message translates to:
  /// **'вибрано вручну'**
  String get categorySourceUser;

  /// Category set by a rule.
  ///
  /// In uk, this message translates to:
  /// **'за правилом'**
  String get categorySourceRule;

  /// Category from the connector mapping.
  ///
  /// In uk, this message translates to:
  /// **'за кодом MCC'**
  String get categorySourceConnector;

  /// Default category.
  ///
  /// In uk, this message translates to:
  /// **'не розібрано'**
  String get categorySourceDefault;

  /// Operation without a category.
  ///
  /// In uk, this message translates to:
  /// **'без категорії'**
  String get categorySourceNone;

  /// Section of a profile's categories.
  ///
  /// In uk, this message translates to:
  /// **'Категорії: {name}'**
  String categoriesOfProfile(String name);

  /// Section of a profile's rules.
  ///
  /// In uk, this message translates to:
  /// **'Правила: {name}'**
  String rulesOfProfile(String name);

  /// Empty category tree.
  ///
  /// In uk, this message translates to:
  /// **'Категорій немає'**
  String get categoriesEmpty;

  /// A system category.
  ///
  /// In uk, this message translates to:
  /// **'системна'**
  String get categorySystem;

  /// Creates a top-level category.
  ///
  /// In uk, this message translates to:
  /// **'Нова категорія'**
  String get categoryCreate;

  /// Creates a subcategory.
  ///
  /// In uk, this message translates to:
  /// **'Нова категорія в «{name}»'**
  String categoryCreateIn(String name);

  /// Menu entry.
  ///
  /// In uk, this message translates to:
  /// **'Додати підкатегорію'**
  String get categoryAddChild;

  /// Confirms deleting a category.
  ///
  /// In uk, this message translates to:
  /// **'Видалити категорію «{name}»? Її операції перейдуть до батьківської, її правила буде видалено.'**
  String categoryDeleteConfirm(String name);

  /// Empty rule list.
  ///
  /// In uk, this message translates to:
  /// **'Правил немає'**
  String get rulesEmpty;

  /// Creates a rule.
  ///
  /// In uk, this message translates to:
  /// **'Нове правило'**
  String get ruleCreate;

  /// Edits a rule.
  ///
  /// In uk, this message translates to:
  /// **'Змінити правило'**
  String get ruleEdit;

  /// Applies a rule to past operations.
  ///
  /// In uk, this message translates to:
  /// **'Застосувати до минулих'**
  String get ruleApply;

  /// How many operations a rule recategorised, as the server counted.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, one{Змінено {count} операцію} few{Змінено {count} операції} many{Змінено {count} операцій} other{Змінено {count} операції}}'**
  String ruleApplied(int count);

  /// Confirms deleting a rule.
  ///
  /// In uk, this message translates to:
  /// **'Видалити правило? Уже призначені категорії залишаться.'**
  String get ruleDeleteConfirm;

  /// Category a rule gives.
  ///
  /// In uk, this message translates to:
  /// **'Категорія призначення'**
  String get ruleCategory;

  /// No target category.
  ///
  /// In uk, this message translates to:
  /// **'Виберіть категорію'**
  String get ruleCategoryRequired;

  /// Rule criterion.
  ///
  /// In uk, this message translates to:
  /// **'Контрагент'**
  String get ruleCounterparty;

  /// Rule criterion.
  ///
  /// In uk, this message translates to:
  /// **'MCC'**
  String get ruleMcc;

  /// MCC is not four digits.
  ///
  /// In uk, this message translates to:
  /// **'Чотири цифри'**
  String get ruleMccInvalid;

  /// Rule criterion.
  ///
  /// In uk, this message translates to:
  /// **'Опис містить'**
  String get ruleDescription;

  /// A rule without criteria.
  ///
  /// In uk, this message translates to:
  /// **'Вкажіть хоча б одну умову'**
  String get ruleMatchRequired;

  /// Rule priority.
  ///
  /// In uk, this message translates to:
  /// **'Пріоритет'**
  String get rulePriority;

  /// Priority help.
  ///
  /// In uk, this message translates to:
  /// **'Менше число перевіряється раніше'**
  String get rulePriorityHint;

  /// Priority is not an integer.
  ///
  /// In uk, this message translates to:
  /// **'Ціле число'**
  String get rulePriorityInvalid;

  /// Rule criterion in the list.
  ///
  /// In uk, this message translates to:
  /// **'контрагент «{value}»'**
  String ruleCounterpartyIs(String value);

  /// Rule criterion in the list.
  ///
  /// In uk, this message translates to:
  /// **'MCC {value}'**
  String ruleMccIs(String value);

  /// Rule criterion in the list.
  ///
  /// In uk, this message translates to:
  /// **'опис містить «{value}»'**
  String ruleDescriptionHas(String value);

  /// Rule criterion in the list.
  ///
  /// In uk, this message translates to:
  /// **'рахунок «{value}»'**
  String ruleAccountIs(String value);

  /// Rule priority in the list.
  ///
  /// In uk, this message translates to:
  /// **'пріоритет {value}'**
  String rulePriorityIs(int value);

  /// Overview: label above the capital total.
  ///
  /// In uk, this message translates to:
  /// **'Капітал'**
  String get overviewCapital;

  /// Screen-reader label of the capital total.
  ///
  /// In uk, this message translates to:
  /// **'Капітал: {amount}'**
  String overviewCapitalLabel(String amount);

  /// Overview: the date of the rates the total was converted with.
  ///
  /// In uk, this message translates to:
  /// **'За курсами НБУ на {date}'**
  String overviewRatesDate(String date);

  /// Overview: the server has no rates now, so balances are shown per account in their own currencies.
  ///
  /// In uk, this message translates to:
  /// **'Курси зараз недоступні, тому загальну суму не пораховано. Нижче — залишки рахунків у їхніх валютах.'**
  String get overviewRatesUnavailable;

  /// Overview: title of the latest operations.
  ///
  /// In uk, this message translates to:
  /// **'Останні операції'**
  String get overviewRecent;

  /// Overview: button opening all operations.
  ///
  /// In uk, this message translates to:
  /// **'Усі'**
  String get overviewAllOperations;

  /// More: transfers section (links between operations).
  ///
  /// In uk, this message translates to:
  /// **'Перекази'**
  String get moreTransfers;

  /// Transfers: show only the server's suggestions.
  ///
  /// In uk, this message translates to:
  /// **'Лише пропозиції'**
  String get linksSuggestedOnly;

  /// Transfers: empty list.
  ///
  /// In uk, this message translates to:
  /// **'Переказів немає.'**
  String get linksEmpty;

  /// Operation: it has no links.
  ///
  /// In uk, this message translates to:
  /// **'Не пов’язана з іншими операціями.'**
  String get linksNone;

  /// Link kind: profit withdrawal.
  ///
  /// In uk, this message translates to:
  /// **'Виведення прибутку'**
  String get linkKindProfitWithdrawal;

  /// Link kind: dividends.
  ///
  /// In uk, this message translates to:
  /// **'Дивіденди'**
  String get linkKindDividends;

  /// Link kind: salary.
  ///
  /// In uk, this message translates to:
  /// **'Зарплата'**
  String get linkKindSalary;

  /// Link kind: other.
  ///
  /// In uk, this message translates to:
  /// **'Інше'**
  String get linkKindOther;

  /// Link status: suggested by the matcher.
  ///
  /// In uk, this message translates to:
  /// **'Пропозиція'**
  String get linkStatusSuggested;

  /// Link status: linked automatically.
  ///
  /// In uk, this message translates to:
  /// **'Пов’язано автоматично'**
  String get linkStatusAuto;

  /// Link status: confirmed.
  ///
  /// In uk, this message translates to:
  /// **'Підтверджено'**
  String get linkStatusConfirmed;

  /// Link status: rejected.
  ///
  /// In uk, this message translates to:
  /// **'Відхилено'**
  String get linkStatusRejected;

  /// Link status: broken by the user.
  ///
  /// In uk, this message translates to:
  /// **'Розірвано'**
  String get linkStatusBroken;

  /// Link type: transfer between own accounts of one profile.
  ///
  /// In uk, this message translates to:
  /// **'Переказ між рахунками'**
  String get linkTypeTransfer;

  /// Link type: transfer between profiles.
  ///
  /// In uk, this message translates to:
  /// **'Між профілями'**
  String get linkTypeInterProfile;

  /// Link action: confirm.
  ///
  /// In uk, this message translates to:
  /// **'Підтвердити'**
  String get linkConfirm;

  /// Link action: reject.
  ///
  /// In uk, this message translates to:
  /// **'Відхилити'**
  String get linkReject;

  /// Link action: break.
  ///
  /// In uk, this message translates to:
  /// **'Розірвати'**
  String get linkBreak;

  /// Confirmation before breaking a link.
  ///
  /// In uk, this message translates to:
  /// **'Розірвати зв’язок? Операції повернуться до своїх категорій.'**
  String get linkBreakConfirm;

  /// Tooltip of the link actions menu.
  ///
  /// In uk, this message translates to:
  /// **'Дії'**
  String get linkActions;

  /// Title of the dialog linking an operation with another profile.
  ///
  /// In uk, this message translates to:
  /// **'Переказ між профілями'**
  String get linkCreateTitle;

  /// Button: link with an operation of another profile.
  ///
  /// In uk, this message translates to:
  /// **'Пов’язати з іншим профілем'**
  String get linkCreate;

  /// Link dialog: the other profile.
  ///
  /// In uk, this message translates to:
  /// **'Профіль'**
  String get linkProfile;

  /// Link dialog: no profile chosen.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть профіль'**
  String get linkProfileRequired;

  /// Link dialog: the other operation.
  ///
  /// In uk, this message translates to:
  /// **'Операція'**
  String get linkOperation;

  /// Link dialog: no operation chosen.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть операцію'**
  String get linkOperationRequired;

  /// Link dialog: kind of the transfer.
  ///
  /// In uk, this message translates to:
  /// **'Вид'**
  String get linkKind;

  /// Link dialog: no kind chosen.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть вид'**
  String get linkKindRequired;

  /// Reconciliation: both service accounts.
  ///
  /// In uk, this message translates to:
  /// **'Усі рахунки'**
  String get reconciliationScopeAll;

  /// Reconciliation: the «in transit» service account.
  ///
  /// In uk, this message translates to:
  /// **'В дорозі'**
  String get reconciliationScopeInTransit;

  /// Reconciliation: the acquiring settlements service account.
  ///
  /// In uk, this message translates to:
  /// **'Розрахунки з еквайрингом'**
  String get reconciliationScopeAcquiring;

  /// Reconciliation: the service account of transfers between profiles (DOM-42).
  ///
  /// In uk, this message translates to:
  /// **'Розрахунки з іншими профілями'**
  String get reconciliationScopeInterProfile;

  /// Reconciliation: nothing is unreconciled.
  ///
  /// In uk, this message translates to:
  /// **'Усе звірено.'**
  String get reconciliationEmpty;

  /// Reconciliation: age of an unreconciled posting in days.
  ///
  /// In uk, this message translates to:
  /// **'{days, plural, =0{Сьогодні} one{{days} день} few{{days} дні} many{{days} днів} other{{days} дня}}'**
  String reconciliationAge(int days);

  /// Title of the statement import.
  ///
  /// In uk, this message translates to:
  /// **'Імпорт виписки'**
  String get importTitle;

  /// Import: the preview is gone (after an hour).
  ///
  /// In uk, this message translates to:
  /// **'Попередній перегляд застарів. Завантажте файл ще раз.'**
  String get importExpired;

  /// Import: there is no manual account to import into.
  ///
  /// In uk, this message translates to:
  /// **'Імпорт можливий лише на ручний рахунок. Створіть його в «Профілях».'**
  String get importNoAccounts;

  /// Import: file format field.
  ///
  /// In uk, this message translates to:
  /// **'Формат'**
  String get importFormat;

  /// Import format: CSV.
  ///
  /// In uk, this message translates to:
  /// **'CSV'**
  String get importFormatCsv;

  /// Import format: Privat24 XLSX statement.
  ///
  /// In uk, this message translates to:
  /// **'Виписка Приват24 (XLSX)'**
  String get importFormatPrivat24;

  /// Import: pick a file.
  ///
  /// In uk, this message translates to:
  /// **'Обрати файл'**
  String get importPick;

  /// Import: no file chosen yet.
  ///
  /// In uk, this message translates to:
  /// **'Файл не обрано'**
  String get importNoFile;

  /// Import: send the file to the server for a preview.
  ///
  /// In uk, this message translates to:
  /// **'Прочитати'**
  String get importUpload;

  /// Import preview counts.
  ///
  /// In uk, this message translates to:
  /// **'Нових: {newCount} · дублікатів: {duplicate} · з помилками: {invalid}'**
  String importCounts(int newCount, int duplicate, int invalid);

  /// Import preview: rows title.
  ///
  /// In uk, this message translates to:
  /// **'Рядки'**
  String get importRows;

  /// Import: post the chosen new rows.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, one{Провести {count} операцію} few{Провести {count} операції} many{Провести {count} операцій} other{Провести {count} операції}}'**
  String importPost(int count);

  /// Import: CSV column mapping title.
  ///
  /// In uk, this message translates to:
  /// **'Стовпці файлу'**
  String get importMapping;

  /// Import mapping: no column.
  ///
  /// In uk, this message translates to:
  /// **'—'**
  String get importColumnNone;

  /// Import: read the file again with the changed columns.
  ///
  /// In uk, this message translates to:
  /// **'Прочитати ще раз'**
  String get importReread;

  /// Import mapping role: date.
  ///
  /// In uk, this message translates to:
  /// **'Дата'**
  String get importColumnDate;

  /// Import mapping role: signed amount.
  ///
  /// In uk, this message translates to:
  /// **'Сума'**
  String get importColumnAmount;

  /// Import mapping role: outgoing amount.
  ///
  /// In uk, this message translates to:
  /// **'Витрата'**
  String get importColumnDebit;

  /// Import mapping role: incoming amount.
  ///
  /// In uk, this message translates to:
  /// **'Надходження'**
  String get importColumnCredit;

  /// Import mapping role: currency.
  ///
  /// In uk, this message translates to:
  /// **'Валюта'**
  String get importColumnCurrency;

  /// Import mapping role: description.
  ///
  /// In uk, this message translates to:
  /// **'Опис'**
  String get importColumnDescription;

  /// Import mapping role: counterparty.
  ///
  /// In uk, this message translates to:
  /// **'Контрагент'**
  String get importColumnCounterparty;

  /// Import mapping role: the bank's operation id.
  ///
  /// In uk, this message translates to:
  /// **'Ідентифікатор банку'**
  String get importColumnExternalId;

  /// Import row status: new.
  ///
  /// In uk, this message translates to:
  /// **'Нова'**
  String get importStatusNew;

  /// Import row status: duplicate.
  ///
  /// In uk, this message translates to:
  /// **'Дублікат'**
  String get importStatusDuplicate;

  /// Import row status: invalid.
  ///
  /// In uk, this message translates to:
  /// **'Помилка'**
  String get importStatusInvalid;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'немає дати'**
  String get importReasonDateMissing;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'дата не читається'**
  String get importReasonDateInvalid;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'немає суми'**
  String get importReasonAmountMissing;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'сума не читається'**
  String get importReasonAmountInvalid;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'нульова сума'**
  String get importReasonAmountZero;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'заповнені і витрата, і надходження'**
  String get importReasonDebitAndCredit;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'невідома валюта'**
  String get importReasonCurrencyInvalid;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'валюта не збігається з рахунком'**
  String get importReasonCurrencyMismatch;

  /// Import row reason: a multi-currency account needs the row's currency.
  ///
  /// In uk, this message translates to:
  /// **'не вказано валюту рядка'**
  String get importReasonCurrencyMissing;

  /// Import into a multi-currency account: the currency the rows are booked in.
  ///
  /// In uk, this message translates to:
  /// **'Валюта рядків'**
  String get importCurrency;

  /// Import currency choice: each row's own currency column.
  ///
  /// In uk, this message translates to:
  /// **'Зі стовпця «Валюта» файлу'**
  String get importCurrencyFromFile;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'забагато знаків після коми'**
  String get importReasonScaleExceeded;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'не вказано стовпці дати чи суми'**
  String get importReasonMappingIncomplete;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'вже є на рахунку'**
  String get importReasonAlreadyImported;

  /// Import row reason.
  ///
  /// In uk, this message translates to:
  /// **'повторюється у файлі'**
  String get importReasonRepeatedInFile;

  /// Import row: its line in the file.
  ///
  /// In uk, this message translates to:
  /// **'рядок {line}'**
  String importLine(int line);

  /// Import result: operations posted.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, one{Проведено {count} операцію} few{Проведено {count} операції} many{Проведено {count} операцій} other{Проведено {count} операції}}'**
  String importPosted(int count);

  /// Import result: rows not posted.
  ///
  /// In uk, this message translates to:
  /// **'Пропущено дублікатів: {duplicate}, з помилками: {invalid}'**
  String importSkipped(int duplicate, int invalid);

  /// Import result: go to the operations.
  ///
  /// In uk, this message translates to:
  /// **'До операцій'**
  String get importToOperations;

  /// Connections: entry that starts a new connection.
  ///
  /// In uk, this message translates to:
  /// **'Підключити банк'**
  String get connectionsAdd;

  /// Connections: the list is empty.
  ///
  /// In uk, this message translates to:
  /// **'Підключень ще немає.'**
  String get connectionsEmpty;

  /// Connections, wide window: nothing chosen in the list yet.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть підключення ліворуч.'**
  String get connectionsSelectHint;

  /// Connections: title of the connector catalog.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть провайдера'**
  String get connectionsCatalogTitle;

  /// Connections: the connector catalog is empty.
  ///
  /// In uk, this message translates to:
  /// **'Сервер поки не пропонує провайдерів.'**
  String get connectionsCatalogEmpty;

  /// Connect form title with the provider name.
  ///
  /// In uk, this message translates to:
  /// **'Підключення: {name}'**
  String connectTitle(String name);

  /// Connect form: the secret token field.
  ///
  /// In uk, this message translates to:
  /// **'Токен'**
  String get connectToken;

  /// Connect form: the request id field next to the token.
  ///
  /// In uk, this message translates to:
  /// **'Ідентифікатор запиту'**
  String get connectRequestId;

  /// Connect form: the public address field.
  ///
  /// In uk, this message translates to:
  /// **'Публічна адреса'**
  String get connectAddress;

  /// Connect form: an empty required field.
  ///
  /// In uk, this message translates to:
  /// **'Заповніть поле'**
  String get connectFieldRequired;

  /// Connect form instruction for a token.
  ///
  /// In uk, this message translates to:
  /// **'Створіть токен доступу в кабінеті провайдера й вставте його сюди. Він зберігається лише зашифрованим на сервері.'**
  String get connectHintToken;

  /// Connect form instruction for a token with a request id.
  ///
  /// In uk, this message translates to:
  /// **'Вставте токен та ідентифікатор запиту з кабінету провайдера. Вони зберігаються лише зашифрованими на сервері.'**
  String get connectHintTokenRequestId;

  /// Connect form instruction for a public address.
  ///
  /// In uk, this message translates to:
  /// **'Вставте публічну адресу гаманця: вона дає змогу лише читати дані.'**
  String get connectHintAddress;

  /// Connect form: the connector needs credentials this build does not know.
  ///
  /// In uk, this message translates to:
  /// **'Ця версія застосунку не вміє підключати такого провайдера. Оновіть застосунок.'**
  String get connectKindUnsupported;

  /// Connect form: submit button.
  ///
  /// In uk, this message translates to:
  /// **'Підключити'**
  String get connectSubmit;

  /// Mark of a money account that belongs to a connection.
  ///
  /// In uk, this message translates to:
  /// **'підключено'**
  String get connectionMark;

  /// Title of the discovered accounts of a connection.
  ///
  /// In uk, this message translates to:
  /// **'Рахунки підключення'**
  String get assignTitle;

  /// Account assignment: what to do.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть для кожного рахунку профіль або не додавайте його.'**
  String get assignHint;

  /// Account assignment: ignore this account.
  ///
  /// In uk, this message translates to:
  /// **'Не додавати'**
  String get assignIgnore;

  /// Account assignment: the profile field of one account.
  ///
  /// In uk, this message translates to:
  /// **'Профіль для «{name}»'**
  String assignProfileFor(String name);

  /// Account assignment: no accounts were discovered.
  ///
  /// In uk, this message translates to:
  /// **'Провайдер не знайшов рахунків.'**
  String get assignNone;

  /// Connection detail: open the account assignment.
  ///
  /// In uk, this message translates to:
  /// **'Рахунки'**
  String get assignEdit;

  /// Connection status active.
  ///
  /// In uk, this message translates to:
  /// **'Працює'**
  String get connectionStatusActive;

  /// Connection status active: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Операції надходять автоматично.'**
  String get connectionStatusActiveHint;

  /// Connection status needs_reauth.
  ///
  /// In uk, this message translates to:
  /// **'Потрібен повторний вхід'**
  String get connectionStatusNeedsReauth;

  /// Connection status needs_reauth: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Провайдер відхилив дані входу. Синхронізацію зупинено, доки ви не підключитеся знову.'**
  String get connectionStatusNeedsReauthHint;

  /// Connection status rate_limited.
  ///
  /// In uk, this message translates to:
  /// **'Провайдер просить зачекати'**
  String get connectionStatusRateLimited;

  /// Connection status rate_limited: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Наступна синхронізація почнеться, щойно провайдер дозволить.'**
  String get connectionStatusRateLimitedHint;

  /// Connection status error.
  ///
  /// In uk, this message translates to:
  /// **'Помилка синхронізації'**
  String get connectionStatusError;

  /// Connection status error: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Остання синхронізація не вдалася. Спробуйте синхронізувати ще раз.'**
  String get connectionStatusErrorHint;

  /// Connection status disabled.
  ///
  /// In uk, this message translates to:
  /// **'Вимкнено'**
  String get connectionStatusDisabled;

  /// Connection status disabled: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Підключення вимкнено, операції не надходять.'**
  String get connectionStatusDisabledHint;

  /// Connection status this build does not know: explanation.
  ///
  /// In uk, this message translates to:
  /// **'Цей стан незнайомий цій версії застосунку.'**
  String get connectionStatusUnknownHint;

  /// Connection needs_reauth: connect again.
  ///
  /// In uk, this message translates to:
  /// **'Ввести дані знову'**
  String get connectionReauth;

  /// Connection: start a sync now.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізувати'**
  String get connectionSync;

  /// Connection: end of the last successful sync.
  ///
  /// In uk, this message translates to:
  /// **'Остання синхронізація: {when}'**
  String connectionLastSync(String when);

  /// Connection: when the queued sync starts.
  ///
  /// In uk, this message translates to:
  /// **'Наступна синхронізація: {when}'**
  String connectionNextSync(String when);

  /// Connection: no successful sync yet.
  ///
  /// In uk, this message translates to:
  /// **'Ще не синхронізовано'**
  String get connectionNeverSynced;

  /// Sync run state queued.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізація в черзі…'**
  String get syncQueued;

  /// Sync run state running.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізація триває…'**
  String get syncRunning;

  /// Sync run state succeeded with its counters.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізовано. Нових операцій: {posted}, уже були: {duplicates}'**
  String syncSucceeded(int posted, int duplicates);

  /// Sync run state failed with its error code.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізація не вдалася ({code})'**
  String syncFailed(String code);

  /// Connection delete dialog title.
  ///
  /// In uk, this message translates to:
  /// **'Видалити підключення «{name}»?'**
  String connectionDeleteTitle(String name);

  /// Connection delete dialog: the question.
  ///
  /// In uk, this message translates to:
  /// **'Що зробити із завантаженими операціями?'**
  String get connectionDeleteQuestion;

  /// Connection delete: keep the accounts and operations archived.
  ///
  /// In uk, this message translates to:
  /// **'Залишити як архів'**
  String get connectionDeleteKeep;

  /// Connection delete: what keeping means.
  ///
  /// In uk, this message translates to:
  /// **'Рахунки й операції залишаться в архіві лише для читання.'**
  String get connectionDeleteKeepHint;

  /// Connection delete: delete the accounts and operations too.
  ///
  /// In uk, this message translates to:
  /// **'Видалити разом'**
  String get connectionDeleteAll;

  /// Connection delete: what deleting together means.
  ///
  /// In uk, this message translates to:
  /// **'Рахунки підключення та всі їхні операції буде видалено.'**
  String get connectionDeleteAllHint;

  /// Sync run running with the counters a live progress event brought.
  ///
  /// In uk, this message translates to:
  /// **'Синхронізація… Отримано операцій: {fetched}, нових: {posted}'**
  String syncProgress(int fetched, int posted);

  /// Re-auth form: the credentials are of another provider customer; suggests a new connection.
  ///
  /// In uk, this message translates to:
  /// **'Ці дані належать іншому клієнту банку, тож до цього підключення їх не додати. Їх можна підключити як нове підключення.'**
  String get reauthMismatchHint;

  /// Re-auth form: button that connects the other customer's credentials as a new connection.
  ///
  /// In uk, this message translates to:
  /// **'Нове підключення'**
  String get reauthConnectNew;

  /// Connect form instruction for Privat24 Business: how to create a read-only token. The quoted names are Privat24's own menu labels.
  ///
  /// In uk, this message translates to:
  /// **'У Приват24 для бізнесу відкрийте «Інтеграція (Автоклієнт)» → «Підключити API». У «Обмеження по сервісам» залиште лише «Отримання балансів і транзакцій за рахунками», тоді токен дає змогу лише читати. Вставте токен сюди: він зберігається лише зашифрованим на сервері.'**
  String get connectHintPrivat24;

  /// Connect form instruction for monobank QR acquiring.
  ///
  /// In uk, this message translates to:
  /// **'Створіть токен в особистому кабінеті monobank для бізнесу (web.monobank.ua) і вставте його сюди. Fynona лише читає платежі еквайрингу; токен зберігається лише зашифрованим на сервері.'**
  String get connectHintMonobankQr;

  /// Connect form instruction for a cash register (Checkbox): licence key and PIN, or login and password.
  ///
  /// In uk, this message translates to:
  /// **'Вкажіть ключ ліцензії каси й PIN-код касира з кабінету Checkbox або логін і пароль касира. Fynona лише читає чеки; дані зберігаються лише зашифрованими на сервері.'**
  String get connectHintLicensePin;

  /// Cash register connect form: sign in with the licence key and the cashier's PIN.
  ///
  /// In uk, this message translates to:
  /// **'Ключ і PIN'**
  String get connectByLicense;

  /// Cash register connect form: sign in with the cashier's login and password.
  ///
  /// In uk, this message translates to:
  /// **'Логін і пароль'**
  String get connectByLogin;

  /// Cash register connect form: the licence key field.
  ///
  /// In uk, this message translates to:
  /// **'Ключ ліцензії каси'**
  String get connectLicenseKey;

  /// Cash register connect form: the cashier's PIN field.
  ///
  /// In uk, this message translates to:
  /// **'PIN-код касира'**
  String get connectPinCode;

  /// Cash register connect form: the cashier's login field.
  ///
  /// In uk, this message translates to:
  /// **'Логін касира'**
  String get connectLogin;

  /// Cash register connect form: the cashier's password field.
  ///
  /// In uk, this message translates to:
  /// **'Пароль касира'**
  String get connectPassword;

  /// Cash register connect form: switch for the provider's test environment.
  ///
  /// In uk, this message translates to:
  /// **'Тестова каса'**
  String get connectTestMode;

  /// Cash register connect form: what the test switch does.
  ///
  /// In uk, this message translates to:
  /// **'Лише для тестового середовища провайдера: тоді завантажуються й тестові чеки.'**
  String get connectTestModeHint;

  /// Operation detail: section of an acquiring payment or refund.
  ///
  /// In uk, this message translates to:
  /// **'Еквайринг'**
  String get acquiringTitle;

  /// Acquiring payment: the full amount the customer paid.
  ///
  /// In uk, this message translates to:
  /// **'Сума платежу'**
  String get acquiringGross;

  /// Acquiring payment: the acquirer's fee.
  ///
  /// In uk, this message translates to:
  /// **'Комісія'**
  String get acquiringFee;

  /// Acquiring payment: the amount the acquirer pays out (gross minus fee).
  ///
  /// In uk, this message translates to:
  /// **'До виплати'**
  String get acquiringNet;

  /// Acquiring payment: the card network's retrieval reference number.
  ///
  /// In uk, this message translates to:
  /// **'RRN'**
  String get acquiringRrn;

  /// Acquiring payment: the approval code.
  ///
  /// In uk, this message translates to:
  /// **'Код авторизації'**
  String get acquiringApprovalCode;

  /// Acquiring payment: the QR cash desk it came through.
  ///
  /// In uk, this message translates to:
  /// **'Каса QR'**
  String get acquiringQrDesk;

  /// Acquiring payment: the bank inflow that pays it out.
  ///
  /// In uk, this message translates to:
  /// **'Виплата'**
  String get acquiringSettlement;

  /// Acquiring payment: hint of the tile that opens the settlement operation.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити операцію виплати'**
  String get acquiringSettlementOpen;

  /// Acquiring payment: no settlement links it yet.
  ///
  /// In uk, this message translates to:
  /// **'Ще не виплачено'**
  String get acquiringUnsettled;

  /// Link type: the acquiring payments one bank inflow pays out.
  ///
  /// In uk, this message translates to:
  /// **'Виплата еквайрингу'**
  String get linkTypeAcquiring;

  /// Link: hint of a linked operation's tile that opens it.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити операцію'**
  String get linkLegOpen;

  /// Operation detail: section of the attached fiscal receipt.
  ///
  /// In uk, this message translates to:
  /// **'Чек'**
  String get receiptTitle;

  /// Receipt: its total.
  ///
  /// In uk, this message translates to:
  /// **'Сума чека'**
  String get receiptTotal;

  /// Receipt: its fiscal number.
  ///
  /// In uk, this message translates to:
  /// **'Фіскальний номер'**
  String get receiptFiscalCode;

  /// Receipt: the payments it was paid with.
  ///
  /// In uk, this message translates to:
  /// **'Оплата'**
  String get receiptPayments;

  /// Receipt payment method: cash.
  ///
  /// In uk, this message translates to:
  /// **'Готівка'**
  String get receiptMethodCash;

  /// Receipt payment method: card.
  ///
  /// In uk, this message translates to:
  /// **'Картка'**
  String get receiptMethodCard;

  /// Receipt type: a sale.
  ///
  /// In uk, this message translates to:
  /// **'Продаж'**
  String get receiptTypeSell;

  /// Receipt type: a return.
  ///
  /// In uk, this message translates to:
  /// **'Повернення'**
  String get receiptTypeReturn;

  /// Receipt type: a service deposit into the cash register.
  ///
  /// In uk, this message translates to:
  /// **'Службове внесення'**
  String get receiptTypeServiceIn;

  /// Receipt type: a service withdrawal from the cash register.
  ///
  /// In uk, this message translates to:
  /// **'Службова видача'**
  String get receiptTypeServiceOut;

  /// Reconciliation filter: card receipts no acquiring payment matched yet.
  ///
  /// In uk, this message translates to:
  /// **'Чеки без платежу'**
  String get reconciliationScopeReceipts;

  /// Reconciliation: no unmatched card receipts.
  ///
  /// In uk, this message translates to:
  /// **'Усі чеки з карткою знайшли свої платежі.'**
  String get reconciliationReceiptsEmpty;

  /// Investments: no custody accounts.
  ///
  /// In uk, this message translates to:
  /// **'Рахунків зберігання ще немає. Додайте брокерський рахунок або гаманець в інвестиційному профілі.'**
  String get investmentsEmpty;

  /// Investments wide window: nothing selected.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть рахунок, щоб побачити позиції'**
  String get investmentsSelectHint;

  /// Investments: a connected custody account has no manual entry (DOM-16).
  ///
  /// In uk, this message translates to:
  /// **'Підключений рахунок: операції надходять із джерела, вручну їх не додати.'**
  String get investmentsConnected;

  /// Investments: add a manual investment operation.
  ///
  /// In uk, this message translates to:
  /// **'Додати операцію'**
  String get investmentsAddOperation;

  /// Investments: holdings section title.
  ///
  /// In uk, this message translates to:
  /// **'Позиції'**
  String get investmentsHoldings;

  /// Investments: no holdings on the account.
  ///
  /// In uk, this message translates to:
  /// **'Позицій поки немає.'**
  String get investmentsHoldingsEmpty;

  /// Holding: book quantity.
  ///
  /// In uk, this message translates to:
  /// **'Кількість: {quantity}'**
  String investmentsQuantity(String quantity);

  /// Holding: latest price with its source and date.
  ///
  /// In uk, this message translates to:
  /// **'Ціна: {price} · {source}, {date}'**
  String investmentsPrice(String price, String source, String date);

  /// Holding: badge of an instrument without any price.
  ///
  /// In uk, this message translates to:
  /// **'Без ціни'**
  String get investmentsUnpriced;

  /// Holding: value in the display currency.
  ///
  /// In uk, this message translates to:
  /// **'Вартість: {value}'**
  String investmentsValue(String value);

  /// Holding: cost of the open lots.
  ///
  /// In uk, this message translates to:
  /// **'Собівартість: {cost}'**
  String investmentsCostBasis(String cost);

  /// Holding: value less cost basis.
  ///
  /// In uk, this message translates to:
  /// **'Нереалізований результат: {pnl}'**
  String investmentsPnl(String pnl);

  /// Holding details: open lots.
  ///
  /// In uk, this message translates to:
  /// **'Лоти (FIFO)'**
  String get investmentsLots;

  /// Holding details: no open lots.
  ///
  /// In uk, this message translates to:
  /// **'Відкритих лотів немає.'**
  String get investmentsLotsEmpty;

  /// One open lot.
  ///
  /// In uk, this message translates to:
  /// **'{date} · {quantity} × {unitCost} = {cost}'**
  String investmentsLot(
    String date,
    String quantity,
    String unitCost,
    String cost,
  );

  /// Holding details: sales matched to lots.
  ///
  /// In uk, this message translates to:
  /// **'Продажі'**
  String get investmentsSales;

  /// One sale.
  ///
  /// In uk, this message translates to:
  /// **'{date} · {quantity} · виручка {proceeds}'**
  String investmentsSale(String date, String quantity, String proceeds);

  /// One sale: realized profit or loss.
  ///
  /// In uk, this message translates to:
  /// **'Реалізований результат: {pnl}'**
  String investmentsRealized(String pnl);

  /// One sale: oversold flag (DOM-71).
  ///
  /// In uk, this message translates to:
  /// **'Продано більше, ніж було в лотах: {quantity}'**
  String investmentsOversold(String quantity);

  /// Holding details: stored prices.
  ///
  /// In uk, this message translates to:
  /// **'Історія цін'**
  String get investmentsPrices;

  /// Holding details: no prices.
  ///
  /// In uk, this message translates to:
  /// **'Цін ще немає.'**
  String get investmentsPricesEmpty;

  /// One stored price.
  ///
  /// In uk, this message translates to:
  /// **'{date} · {price} · {source}'**
  String investmentsPriceRow(String date, String price, String source);

  /// Holding details: enter a manual price.
  ///
  /// In uk, this message translates to:
  /// **'Додати ціну'**
  String get investmentsAddPrice;

  /// Holding details: no manual price for a provider-priced instrument.
  ///
  /// In uk, this message translates to:
  /// **'Ціну цього інструмента надає джерело.'**
  String get investmentsProviderPriced;

  /// Price source manual.
  ///
  /// In uk, this message translates to:
  /// **'вручну'**
  String get priceSourceManual;

  /// Price source nbu.
  ///
  /// In uk, this message translates to:
  /// **'НБУ'**
  String get priceSourceNbu;

  /// Price source global_setting (USDT, USDC).
  ///
  /// In uk, this message translates to:
  /// **'налаштування'**
  String get priceSourceGlobal;

  /// Price source identity (a currency).
  ///
  /// In uk, this message translates to:
  /// **'валюта'**
  String get priceSourceIdentity;

  /// Instrument class stock.
  ///
  /// In uk, this message translates to:
  /// **'Акції'**
  String get instrumentClassStock;

  /// Instrument class bond.
  ///
  /// In uk, this message translates to:
  /// **'Облігації'**
  String get instrumentClassBond;

  /// Instrument class etf.
  ///
  /// In uk, this message translates to:
  /// **'ETF'**
  String get instrumentClassEtf;

  /// Instrument class fund.
  ///
  /// In uk, this message translates to:
  /// **'Фонди'**
  String get instrumentClassFund;

  /// Instrument class metal.
  ///
  /// In uk, this message translates to:
  /// **'Метали'**
  String get instrumentClassMetal;

  /// Instrument class crypto.
  ///
  /// In uk, this message translates to:
  /// **'Криптовалюта'**
  String get instrumentClassCrypto;

  /// Instrument class other.
  ///
  /// In uk, this message translates to:
  /// **'Інше'**
  String get instrumentClassOther;

  /// Structure of assets: money on the accounts.
  ///
  /// In uk, this message translates to:
  /// **'Гроші'**
  String get assetsMoney;

  /// Investment operation buy.
  ///
  /// In uk, this message translates to:
  /// **'Купівля'**
  String get investmentTypeBuy;

  /// Investment operation sell.
  ///
  /// In uk, this message translates to:
  /// **'Продаж'**
  String get investmentTypeSell;

  /// Investment operation dividend.
  ///
  /// In uk, this message translates to:
  /// **'Дивіденди'**
  String get investmentTypeDividend;

  /// Investment operation split.
  ///
  /// In uk, this message translates to:
  /// **'Спліт'**
  String get investmentTypeSplit;

  /// Investment operation dialog: type field.
  ///
  /// In uk, this message translates to:
  /// **'Тип'**
  String get investmentType;

  /// Investment operation dialog: instrument field.
  ///
  /// In uk, this message translates to:
  /// **'Інструмент'**
  String get investmentInstrument;

  /// Investment operation dialog: no instrument chosen.
  ///
  /// In uk, this message translates to:
  /// **'Оберіть інструмент'**
  String get investmentInstrumentRequired;

  /// Investment operation dialog: quantity.
  ///
  /// In uk, this message translates to:
  /// **'Кількість'**
  String get investmentQuantity;

  /// Investment operation dialog: split quantity.
  ///
  /// In uk, this message translates to:
  /// **'Зміна кількості (зі знаком)'**
  String get investmentSplitQuantity;

  /// Investment operation dialog: split quantity invalid.
  ///
  /// In uk, this message translates to:
  /// **'Число зі знаком, напр. 10 або -5'**
  String get investmentSplitInvalid;

  /// Investment operation dialog: gross cash.
  ///
  /// In uk, this message translates to:
  /// **'Сума'**
  String get investmentAmount;

  /// Investment operation dialog: trade commission.
  ///
  /// In uk, this message translates to:
  /// **'Комісія (необов\'язково)'**
  String get investmentCommission;

  /// Investment operation dialog: dividend withholding.
  ///
  /// In uk, this message translates to:
  /// **'Утриманий податок (необов\'язково)'**
  String get investmentWithheld;

  /// Instrument dialog title and picker action.
  ///
  /// In uk, this message translates to:
  /// **'Новий інструмент'**
  String get instrumentCreate;

  /// Instrument dialog: class.
  ///
  /// In uk, this message translates to:
  /// **'Клас'**
  String get instrumentClass;

  /// Instrument dialog: name.
  ///
  /// In uk, this message translates to:
  /// **'Назва'**
  String get instrumentName;

  /// Instrument dialog: scale.
  ///
  /// In uk, this message translates to:
  /// **'Знаків після коми (0–18)'**
  String get instrumentScale;

  /// Instrument dialog: scale invalid.
  ///
  /// In uk, this message translates to:
  /// **'Ціле число від 0 до 18'**
  String get instrumentScaleInvalid;

  /// Instrument dialog: which identifier.
  ///
  /// In uk, this message translates to:
  /// **'Ідентифікатор'**
  String get instrumentIdentifier;

  /// Instrument dialog: identify by ISIN.
  ///
  /// In uk, this message translates to:
  /// **'ISIN'**
  String get instrumentByIsin;

  /// Instrument dialog: identify by ticker.
  ///
  /// In uk, this message translates to:
  /// **'Тікер і біржа'**
  String get instrumentByTicker;

  /// Instrument dialog: identify by network.
  ///
  /// In uk, this message translates to:
  /// **'Токен у мережі'**
  String get instrumentByToken;

  /// Instrument dialog: ticker.
  ///
  /// In uk, this message translates to:
  /// **'Тікер'**
  String get instrumentTicker;

  /// Instrument dialog: exchange.
  ///
  /// In uk, this message translates to:
  /// **'Біржа (необов\'язково)'**
  String get instrumentExchange;

  /// Instrument dialog: network.
  ///
  /// In uk, this message translates to:
  /// **'Мережа, напр. ethereum'**
  String get instrumentNetwork;

  /// Instrument dialog: token contract.
  ///
  /// In uk, this message translates to:
  /// **'Контракт (порожньо для нативної монети)'**
  String get instrumentContract;

  /// Instrument dialog: a required identifier is empty.
  ///
  /// In uk, this message translates to:
  /// **'Обов\'язкове поле'**
  String get instrumentFieldRequired;

  /// Instrument dialog: 409 instrument.duplicate on the identifier.
  ///
  /// In uk, this message translates to:
  /// **'Такий інструмент уже є'**
  String get instrumentDuplicate;

  /// Manual price dialog title.
  ///
  /// In uk, this message translates to:
  /// **'Ціна інструмента'**
  String get priceCreateTitle;

  /// Manual price dialog: price.
  ///
  /// In uk, this message translates to:
  /// **'Ціна за одиницю'**
  String get priceAmount;

  /// Overview: holdings part of the capital total.
  ///
  /// In uk, this message translates to:
  /// **'З них інвестиції: {amount}'**
  String overviewHoldingsPart(String amount);

  /// Overview: unpriced holdings note.
  ///
  /// In uk, this message translates to:
  /// **'Інструментів без ціни, не враховано: {count}'**
  String overviewUnpriced(int count);

  /// Overview: structure of assets title.
  ///
  /// In uk, this message translates to:
  /// **'Структура активів'**
  String get overviewStructure;

  /// Screen-reader label of one structure row.
  ///
  /// In uk, this message translates to:
  /// **'{name}: {amount}, {percent} відсотків'**
  String overviewStructureLabel(String name, String amount, int percent);

  /// Structure of assets: the share of one row in whole percent.
  ///
  /// In uk, this message translates to:
  /// **'{percent} %'**
  String overviewShare(int percent);

  /// Intro of the IBKR Flex form.
  ///
  /// In uk, this message translates to:
  /// **'Fynona читає звіти Interactive Brokers через Flex Web Service: лише читання, без доступу до торгівлі. Налаштуйте його в Client Portal:'**
  String get connectHintIbkr;

  /// IBKR instruction step: the token.
  ///
  /// In uk, this message translates to:
  /// **'Performance & Reports → Flex Queries → Flex Web Service Configuration: увімкніть сервіс і створіть токен. Строк дії — від 6 годин до 1 року; коли він мине, підключення попросить новий токен. Обмеження за IP залиште порожнім: токен використовує сервер Fynona, а не ваш пристрій. Новий токен скасовує попередній.'**
  String get ibkrStepToken;

  /// IBKR instruction step: the Activity Flex Query sections.
  ///
  /// In uk, this message translates to:
  /// **'Flex Queries → Activity Flex Query → «+»: увімкніть розділи Account Information, Cash Report, Cash Transactions, Corporate Actions, Open Positions, Financial Instrument Information і Trades, у кожному — усі поля. Оберіть для Trades — Execution; для Cash Transactions і Corporate Actions — Detail; для Open Positions — Summary.'**
  String get ibkrStepQuery;

  /// IBKR instruction step: format and period.
  ///
  /// In uk, this message translates to:
  /// **'Delivery Configuration: формат XML, період Last 365 Calendar Days, формат дати yyyyMMdd або yyyy-MM-dd. Збережіть запит.'**
  String get ibkrStepFormat;

  /// IBKR instruction step: paste.
  ///
  /// In uk, this message translates to:
  /// **'Скопіюйте Query ID зі списку запитів і вставте його та токен нижче. Вони зберігаються лише зашифрованими на сервері.'**
  String get ibkrStepPaste;

  /// Field label: the Flex token.
  ///
  /// In uk, this message translates to:
  /// **'Flex-токен'**
  String get ibkrToken;

  /// Field label: the Flex Query ID.
  ///
  /// In uk, this message translates to:
  /// **'Query ID'**
  String get ibkrQueryId;

  /// IBKR refused the token (422 connection.credentials_invalid).
  ///
  /// In uk, this message translates to:
  /// **'IBKR не прийняв токен або Query ID: токен недійсний чи строк його дії минув. Створіть новий токен у Flex Web Service Configuration і перевірте Query ID.'**
  String get ibkrErrorToken;

  /// IBKR rate-limited the token (503 with Retry-After).
  ///
  /// In uk, this message translates to:
  /// **'IBKR обмежує кількість запитів цього токена (до 10 на хвилину). Спробуйте знову через {minutes} хв.'**
  String ibkrErrorRateLimit(int minutes);

  /// IBKR did not answer or refused the request (503 without Retry-After), most often an IP restriction.
  ///
  /// In uk, this message translates to:
  /// **'IBKR не відповів або відхилив запит. Найчастіше токен обмежено IP-адресою: створіть новий токен без обмеження за IP. Також перевірте, що Query ID — це Activity Flex Query цього рахунку. Інакше спробуйте пізніше.'**
  String get ibkrErrorUnavailable;

  /// Intro of the wallet form.
  ///
  /// In uk, this message translates to:
  /// **'Вставте публічну адресу гаманця: вона дає змогу лише читати баланс. Fynona читає монету мережі й популярні токени (USDT і USDC в Ethereum, USDT у Tron). У списках адреса показується скорочено.'**
  String get connectHintWallet;

  /// Field label: the wallet's network.
  ///
  /// In uk, this message translates to:
  /// **'Мережа'**
  String get walletNetwork;

  /// Network name.
  ///
  /// In uk, this message translates to:
  /// **'Bitcoin'**
  String get networkBitcoin;

  /// Network name.
  ///
  /// In uk, this message translates to:
  /// **'Ethereum'**
  String get networkEthereum;

  /// Network name.
  ///
  /// In uk, this message translates to:
  /// **'Tron'**
  String get networkTron;

  /// The address is not one of the chosen network.
  ///
  /// In uk, this message translates to:
  /// **'Це не адреса мережі {network}. Перевірте, що її скопійовано повністю.'**
  String walletAddressInvalid(String network);

  /// Connect an IBKR account or a wallet from Investments.
  ///
  /// In uk, this message translates to:
  /// **'Підключити IBKR або гаманець'**
  String get investmentsConnect;

  /// Investments: why connecting is not offered for the selected profile.
  ///
  /// In uk, this message translates to:
  /// **'Щоб підключити IBKR або гаманець, оберіть інвестиційний профіль або створіть його.'**
  String get investmentsConnectHint;

  /// Section: book quantity vs the source's.
  ///
  /// In uk, this message translates to:
  /// **'Звірка з джерелом'**
  String get reconTitle;

  /// One reconciliation row.
  ///
  /// In uk, this message translates to:
  /// **'Облік: {book} · Джерело: {reported}'**
  String reconRow(String book, String reported);

  /// When the source reported the quantity.
  ///
  /// In uk, this message translates to:
  /// **'Дані джерела на {date}'**
  String reconReportedAt(String date);

  /// The difference of a reconciliation row.
  ///
  /// In uk, this message translates to:
  /// **'Різниця: {difference}'**
  String reconDifference(String difference);

  /// Zero difference.
  ///
  /// In uk, this message translates to:
  /// **'Збігається'**
  String get reconMatch;

  /// Why a difference appears and what to do.
  ///
  /// In uk, this message translates to:
  /// **'Кількість в обліку не збігається з даними джерела: частину операцій не завантажено або завантажено двічі. Синхронізуйте підключення; для IBKR перевірте, що Flex Query охоплює всі угоди, для гаманця — що ручні операції не дублюють синхронізовані.'**
  String get reconMismatchHint;

  /// No reported quantity yet.
  ///
  /// In uk, this message translates to:
  /// **'Джерело ще не повідомило кількість: синхронізуйте підключення.'**
  String get reconNoReport;

  /// Wallet section: tokens a sync found that wait for a decision.
  ///
  /// In uk, this message translates to:
  /// **'Знайдено'**
  String get discoveredTitle;

  /// What the Found section is.
  ///
  /// In uk, this message translates to:
  /// **'Токени, які синхронізація знайшла на гаманці. Відстежуйте токен, щоб він увійшов у капітал, або ігноруйте його.'**
  String get discoveredHint;

  /// Found section without tokens.
  ///
  /// In uk, this message translates to:
  /// **'Нових токенів не знайдено.'**
  String get discoveredEmpty;

  /// The balance the last sync read, with the symbol.
  ///
  /// In uk, this message translates to:
  /// **'Баланс: {quantity}'**
  String discoveredBalance(String quantity);

  /// Button: track a found token.
  ///
  /// In uk, this message translates to:
  /// **'Відстежувати'**
  String get discoveredTrack;

  /// Button: ignore a found token.
  ///
  /// In uk, this message translates to:
  /// **'Ігнорувати'**
  String get discoveredIgnore;

  /// Button: return an ignored token to the found ones.
  ///
  /// In uk, this message translates to:
  /// **'Повернути'**
  String get discoveredRestore;

  /// Screen reader label of the track button.
  ///
  /// In uk, this message translates to:
  /// **'Відстежувати {symbol}'**
  String discoveredTrackLabel(String symbol);

  /// Screen reader label of the ignore button.
  ///
  /// In uk, this message translates to:
  /// **'Ігнорувати {symbol}'**
  String discoveredIgnoreLabel(String symbol);

  /// Screen reader label of the restore button.
  ///
  /// In uk, this message translates to:
  /// **'Повернути {symbol}'**
  String discoveredRestoreLabel(String symbol);

  /// Collapsed list of ignored tokens.
  ///
  /// In uk, this message translates to:
  /// **'Проігноровані: {count}'**
  String discoveredIgnored(int count);

  /// Badge on a wallet connection.
  ///
  /// In uk, this message translates to:
  /// **'Знайдені токени чекають рішення: {count}'**
  String discoveredWaiting(int count);

  /// Marks an estimated cost of a wallet lot.
  ///
  /// In uk, this message translates to:
  /// **'оціночна'**
  String get investmentsEstimated;

  /// What an estimated cost is.
  ///
  /// In uk, this message translates to:
  /// **'Оціночна собівартість: приріст балансу гаманця за ціною на момент знімка, а не ціна купівлі.'**
  String get investmentsEstimatedHint;

  /// Portfolio screen title without a profile name.
  ///
  /// In uk, this message translates to:
  /// **'Портфель'**
  String get portfolioTitle;

  /// Portfolio of an investment profile: tile and screen title.
  ///
  /// In uk, this message translates to:
  /// **'Портфель «{name}»'**
  String portfolioOf(String name);

  /// Portfolio tile subtitle.
  ///
  /// In uk, this message translates to:
  /// **'Цільовий розподіл і ребалансування'**
  String get portfolioSubtitle;

  /// Portfolio: current vs target allocation section title.
  ///
  /// In uk, this message translates to:
  /// **'Розподіл: зараз і ціль'**
  String get portfolioAllocation;

  /// Portfolio: value of the priced instruments and the valuation date.
  ///
  /// In uk, this message translates to:
  /// **'Оцінено інструментів: {amount} на {date}'**
  String portfolioTotal(String amount, String date);

  /// Portfolio: no priced instruments.
  ///
  /// In uk, this message translates to:
  /// **'Оцінених інструментів ще немає.'**
  String get portfolioAllocationEmpty;

  /// Portfolio: money on the profile's accounts, outside the weights.
  ///
  /// In uk, this message translates to:
  /// **'Гроші поза розподілом: {amount}'**
  String portfolioCash(String amount);

  /// Portfolio: holdings left out of the weights section title.
  ///
  /// In uk, this message translates to:
  /// **'Не враховано'**
  String get portfolioUnpriced;

  /// Portfolio: one holding left out and why.
  ///
  /// In uk, this message translates to:
  /// **'{name}: {quantity} — {reason}'**
  String portfolioUnpricedRow(String name, String quantity, String reason);

  /// Portfolio: left out, no price.
  ///
  /// In uk, this message translates to:
  /// **'немає ціни'**
  String get portfolioNoPrice;

  /// Portfolio: left out, no rate of the price currency.
  ///
  /// In uk, this message translates to:
  /// **'немає курсу валюти ціни'**
  String get portfolioNoRate;

  /// Screen-reader label of an allocation row with a target.
  ///
  /// In uk, this message translates to:
  /// **'{name}: {value}, зараз {current} відсотків, ціль {target} відсотків'**
  String portfolioRowLabel(
    String name,
    String value,
    String current,
    String target,
  );

  /// Screen-reader label of an allocation row without a target.
  ///
  /// In uk, this message translates to:
  /// **'{name}: {value}, зараз {current} відсотків, без цілі'**
  String portfolioRowLabelNoTarget(String name, String value, String current);

  /// Allocation row: current weight.
  ///
  /// In uk, this message translates to:
  /// **'Зараз: {percent} %'**
  String portfolioCurrent(String percent);

  /// Allocation row: target weight.
  ///
  /// In uk, this message translates to:
  /// **'Ціль: {percent} %'**
  String portfolioTarget(String percent);

  /// Allocation row: held without a target.
  ///
  /// In uk, this message translates to:
  /// **'Без цілі'**
  String get portfolioNoTarget;

  /// Portfolio: targets section title.
  ///
  /// In uk, this message translates to:
  /// **'Цільовий розподіл'**
  String get portfolioTargets;

  /// Portfolio: no targets yet.
  ///
  /// In uk, this message translates to:
  /// **'Цілей ще немає.'**
  String get portfolioTargetsEmpty;

  /// A target weight.
  ///
  /// In uk, this message translates to:
  /// **'{percent} %'**
  String portfolioPercent(String percent);

  /// Portfolio: edit the targets (tile and dialog title).
  ///
  /// In uk, this message translates to:
  /// **'Змінити цілі'**
  String get portfolioEditTargets;

  /// Targets editor: what the targets are by.
  ///
  /// In uk, this message translates to:
  /// **'Цілі за'**
  String get portfolioBasis;

  /// Targets editor: by instrument class.
  ///
  /// In uk, this message translates to:
  /// **'класами інструментів'**
  String get portfolioBasisClass;

  /// Targets editor: by instrument.
  ///
  /// In uk, this message translates to:
  /// **'інструментами'**
  String get portfolioBasisInstrument;

  /// Targets editor: the profile holds no instrument.
  ///
  /// In uk, this message translates to:
  /// **'У портфелі ще немає інструментів.'**
  String get portfolioNoInstruments;

  /// Targets editor: a weight the server refuses.
  ///
  /// In uk, this message translates to:
  /// **'Відсоток більше 0 і до 100, не більше 4 знаків після коми'**
  String get portfolioWeightInvalid;

  /// Targets editor: live exact sum of the weights.
  ///
  /// In uk, this message translates to:
  /// **'Разом: {sum} %'**
  String portfolioSum(String sum);

  /// Targets editor: the sum must be exactly 100.
  ///
  /// In uk, this message translates to:
  /// **'має бути рівно 100 %'**
  String get portfolioSumNeeded;

  /// Rebalancing calculator section title.
  ///
  /// In uk, this message translates to:
  /// **'Калькулятор ребалансування'**
  String get calculatorTitle;

  /// Calculator: nothing is executed, taxes ignored (DOM-76).
  ///
  /// In uk, this message translates to:
  /// **'Це лише розрахунок: нічого не купується й не продається, податки не враховано.'**
  String get calculatorNote;

  /// Calculator: no targets yet.
  ///
  /// In uk, this message translates to:
  /// **'Спершу задайте цілі.'**
  String get calculatorNeedsTargets;

  /// Calculator: mode field.
  ///
  /// In uk, this message translates to:
  /// **'Режим'**
  String get calculatorMode;

  /// Calculator mode: rebalance.
  ///
  /// In uk, this message translates to:
  /// **'Ребалансування'**
  String get calculatorRebalance;

  /// Calculator mode: deposit.
  ///
  /// In uk, this message translates to:
  /// **'Поповнення'**
  String get calculatorDeposit;

  /// Calculator mode: withdraw.
  ///
  /// In uk, this message translates to:
  /// **'Виведення'**
  String get calculatorWithdraw;

  /// Calculator: amount to deposit or withdraw.
  ///
  /// In uk, this message translates to:
  /// **'Сума'**
  String get calculatorAmount;

  /// Calculator: run.
  ///
  /// In uk, this message translates to:
  /// **'Розрахувати'**
  String get calculatorRun;

  /// Calculator: not on the plan (402); targets stay editable.
  ///
  /// In uk, this message translates to:
  /// **'Калькулятор не входить у ваш тариф. Цілі можна задавати на будь-якому тарифі.'**
  String get calculatorUpgrade;

  /// Calculator: suggested trades title with the mode.
  ///
  /// In uk, this message translates to:
  /// **'Пропоновані угоди: {mode}'**
  String calculatorTrades(String mode);

  /// Calculator: no trades needed.
  ///
  /// In uk, this message translates to:
  /// **'Портфель уже відповідає цілям.'**
  String get calculatorBalanced;

  /// Calculator: a suggested buy.
  ///
  /// In uk, this message translates to:
  /// **'Купити {quantity} {name} на {amount}'**
  String calculatorBuy(String quantity, String name, String amount);

  /// Calculator: a suggested sale.
  ///
  /// In uk, this message translates to:
  /// **'Продати {quantity} {name} на {amount}'**
  String calculatorSell(String quantity, String name, String amount);

  /// Calculator: unit price of a trade.
  ///
  /// In uk, this message translates to:
  /// **'Ціна: {price}'**
  String calculatorPrice(String price);

  /// Calculator: value of the targeted holdings before and after.
  ///
  /// In uk, this message translates to:
  /// **'Вартість: {before} → {after}'**
  String calculatorTotals(String before, String after);

  /// Calculator: money the trades leave.
  ///
  /// In uk, this message translates to:
  /// **'Залишок грошей: {amount}'**
  String calculatorCashLeft(String amount);

  /// Calculator: a target without a priced instrument.
  ///
  /// In uk, this message translates to:
  /// **'Ціль «{name}» недосяжна: немає інструмента з ціною'**
  String calculatorUnreachable(String name);

  /// Targets editor: the unit after a weight field.
  ///
  /// In uk, this message translates to:
  /// **'%'**
  String get portfolioPercentSign;

  /// Connected broker account: the part of the balance in one currency posted by provisional trades (IBKR trade confirmations), left out of the reconciliation difference.
  ///
  /// In uk, this message translates to:
  /// **'Попередні угоди: {amount} — їх підтвердить наступна щоденна виписка, у різницю з банком вони не входять'**
  String moneyAccountProvisional(String amount);

  /// Reconciliation row: the part of the book quantity held by provisional trades.
  ///
  /// In uk, this message translates to:
  /// **'З них попередні: {quantity} — угоди за сьогодні, джерело ще їх не звітувало, тож у звірку вони не входять'**
  String reconProvisional(String quantity);

  /// Holding: the part of the quantity held by provisional trades.
  ///
  /// In uk, this message translates to:
  /// **'Попередня: {quantity} — угоди за сьогодні, їх підтвердить наступна щоденна виписка'**
  String investmentsProvisionalQuantity(String quantity);

  /// Marks a provisional trade or lot (IBKR trade confirmation not yet in the daily statement).
  ///
  /// In uk, this message translates to:
  /// **'попередня'**
  String get investmentsProvisional;

  /// What a provisional trade is.
  ///
  /// In uk, this message translates to:
  /// **'Попередня угода: IBKR підтвердив виконання, але щоденна виписка її ще не містить. Наступна виписка підтвердить угоду, виправить її суми або скасує.'**
  String get investmentsProvisionalHint;

  /// IBKR setup: the optional Trade Confirmation Flex Query.
  ///
  /// In uk, this message translates to:
  /// **'Необов\'язково, для угод за сьогодні: Flex Queries → Trade Confirmation Flex Query → «+»: увімкніть розділ Trade Confirmations з полями Account ID, Trade ID, Execution ID, Symbol, Asset Category, Currency, Buy/Sell, Quantity, Price, Commission, Date/Time і Trade Date (або всі поля); формат XML, період Today. Збережіть запит і вставте його Query ID у поле «Query ID підтверджень угод». Тоді угоди з\'являтимуться за кілька хвилин як попередні, а щоденна виписка їх підтвердить.'**
  String get ibkrStepConfirms;

  /// Field: the Query ID of the IBKR Trade Confirmation Flex Query.
  ///
  /// In uk, this message translates to:
  /// **'Query ID підтверджень угод'**
  String get ibkrConfirmQueryId;

  /// Field: the optional Query ID of the IBKR Trade Confirmation Flex Query.
  ///
  /// In uk, this message translates to:
  /// **'Query ID підтверджень угод (необов\'язково)'**
  String get ibkrConfirmQueryIdOptional;

  /// Re-auth: leaving the confirmations Query ID empty keeps the stored one.
  ///
  /// In uk, this message translates to:
  /// **'Порожнє поле залишає збережений Query ID підтверджень без змін.'**
  String get ibkrConfirmQueryIdKeep;

  /// Validation: the confirmations Query ID is not digits.
  ///
  /// In uk, this message translates to:
  /// **'Query ID складається лише з цифр.'**
  String get ibkrConfirmQueryIdDigits;

  /// Hint of the form that adds a Trade Confirmation Query ID to an IBKR connection.
  ///
  /// In uk, this message translates to:
  /// **'Додайте Trade Confirmation Flex Query, щоб угоди за сьогодні з\'являлися одразу як попередні. IBKR перевіряє запити разом із токеном, тож введіть токен і Query ID звіту ще раз:'**
  String get ibkrConfirmsHint;

  /// Action on an IBKR connection: add the Trade Confirmation Query ID.
  ///
  /// In uk, this message translates to:
  /// **'Додати для угод за сьогодні'**
  String get connectionAddConfirms;

  /// Analytics: go to the previous month.
  ///
  /// In uk, this message translates to:
  /// **'Попередній місяць'**
  String get analyticsPrevMonth;

  /// Analytics: go to the next month.
  ///
  /// In uk, this message translates to:
  /// **'Наступний місяць'**
  String get analyticsNextMonth;

  /// Analytics: the period button read by a screen reader; tapping it picks a custom range.
  ///
  /// In uk, this message translates to:
  /// **'Період: {period}. Обрати інший'**
  String analyticsPeriodLabel(String period);

  /// Analytics: the display currency menu.
  ///
  /// In uk, this message translates to:
  /// **'Валюта показу'**
  String get analyticsCurrency;

  /// Analytics: the user's own display currency in the currency menu.
  ///
  /// In uk, this message translates to:
  /// **'Моя валюта'**
  String get analyticsCurrencyDefault;

  /// Analytics: open Операції filtered by the selected profile and the period (the profile report).
  ///
  /// In uk, this message translates to:
  /// **'Звіт профілю'**
  String get analyticsProfileReport;

  /// Analytics: cash flow section title.
  ///
  /// In uk, this message translates to:
  /// **'Грошовий потік'**
  String get analyticsCashFlow;

  /// Analytics: categories section title.
  ///
  /// In uk, this message translates to:
  /// **'Категорії'**
  String get analyticsCategories;

  /// Analytics: capital trend section title.
  ///
  /// In uk, this message translates to:
  /// **'Динаміка капіталу'**
  String get analyticsCapitalTrend;

  /// Analytics: FOP turnover section title.
  ///
  /// In uk, this message translates to:
  /// **'Оборот ФОП'**
  String get analyticsFopTurnover;

  /// Analytics: a period without operations.
  ///
  /// In uk, this message translates to:
  /// **'За цей період операцій немає'**
  String get analyticsEmpty;

  /// Analytics: a period without capital points.
  ///
  /// In uk, this message translates to:
  /// **'За цей період даних про капітал немає'**
  String get analyticsCapitalEmpty;

  /// Analytics: the cash flow of the whole period.
  ///
  /// In uk, this message translates to:
  /// **'Надходження {inflow} · витрати {outflow} · різниця {net}'**
  String analyticsFlowSummary(String inflow, String outflow, String net);

  /// Analytics: what a screen reader says for one period of the cash flow chart.
  ///
  /// In uk, this message translates to:
  /// **'{period}: надходження {inflow}, витрати {outflow}, різниця {net}'**
  String analyticsBucketLabel(
    String period,
    String inflow,
    String outflow,
    String net,
  );

  /// Analytics: money between the user's profiles, shown apart for one profile.
  ///
  /// In uk, this message translates to:
  /// **'Між профілями: надійшло {inflow}, передано {outflow}'**
  String analyticsInterProfile(String inflow, String outflow);

  /// Analytics: what a screen reader says for one point of the capital trend.
  ///
  /// In uk, this message translates to:
  /// **'{date}: капітал {total}'**
  String analyticsPointLabel(String date, String total);

  /// Analytics: the capital at the end of the period.
  ///
  /// In uk, this message translates to:
  /// **'На кінець періоду: {total}'**
  String analyticsCapitalLast(String total);

  /// Analytics: show expense categories.
  ///
  /// In uk, this message translates to:
  /// **'Витрати'**
  String get analyticsExpense;

  /// Analytics: show income categories.
  ///
  /// In uk, this message translates to:
  /// **'Надходження'**
  String get analyticsIncome;

  /// Analytics: what a screen reader says for one category row.
  ///
  /// In uk, this message translates to:
  /// **'{name}: {value}'**
  String analyticsCategoryLabel(String name, String value);

  /// Analytics: the FOP turnover in percent of the limit, as the server rounded it.
  ///
  /// In uk, this message translates to:
  /// **'{percent} %'**
  String analyticsPercent(String percent);

  /// Analytics: FOP revenue against the group limit.
  ///
  /// In uk, this message translates to:
  /// **'{revenue} з {limit}'**
  String analyticsFopDetail(String revenue, String limit);

  /// Analytics: FOP turnover below 80 % of the limit.
  ///
  /// In uk, this message translates to:
  /// **'У межах ліміту'**
  String get analyticsFopOk;

  /// Analytics: FOP turnover from 80 % of the limit.
  ///
  /// In uk, this message translates to:
  /// **'Понад 80 % ліміту'**
  String get analyticsFopWarning;

  /// Analytics: FOP turnover from 100 % of the limit.
  ///
  /// In uk, this message translates to:
  /// **'Ліміт перевищено'**
  String get analyticsFopExceeded;

  /// Analytics: what a screen reader says for one FOP turnover bar.
  ///
  /// In uk, this message translates to:
  /// **'{name}, {regime}: оборот {revenue} з ліміту {limit}, {percent} %. {state}'**
  String analyticsFopLabel(
    String name,
    String regime,
    String revenue,
    String limit,
    String percent,
    String state,
  );

  /// Analytics: FOP turnover of a profile of another template.
  ///
  /// In uk, this message translates to:
  /// **'{name}: це не профіль ФОП'**
  String analyticsFopNotFop(String name);

  /// Analytics: a FOP without a tax regime on the date.
  ///
  /// In uk, this message translates to:
  /// **'{name}: на цю дату не вказано групу оподаткування'**
  String analyticsFopNoRegime(String name);

  /// Analytics: a FOP group without a revenue limit.
  ///
  /// In uk, this message translates to:
  /// **'{name}: для цієї групи ліміту обороту немає'**
  String analyticsFopNoLimit(String name);

  /// Analytics: the limit of the year is not in the reference data yet.
  ///
  /// In uk, this message translates to:
  /// **'{name}: ліміт на цей рік ще не внесено'**
  String analyticsFopNoLimitVersion(String name);

  /// Analytics and totals: some amounts are left out for missing rates.
  ///
  /// In uk, this message translates to:
  /// **'Неповні дані: немає курсів {list}'**
  String analyticsPartialRates(String list);

  /// Analytics: some instruments are left out for missing prices.
  ///
  /// In uk, this message translates to:
  /// **'Неповні дані: немає цін {list}'**
  String analyticsPartialPrices(String list);

  /// A shortened list with the number of items left out.
  ///
  /// In uk, this message translates to:
  /// **'{list} та ще {count}'**
  String analyticsListMore(String list, String count);

  /// Операції totals bar: the number of operations the filters select.
  ///
  /// In uk, this message translates to:
  /// **'{count, plural, one{{count} операція} few{{count} операції} many{{count} операцій} other{{count} операції}}'**
  String operationsTotalsCount(int count);

  /// Операції totals bar: the totals in one currency.
  ///
  /// In uk, this message translates to:
  /// **'{currency}: надходження {inflow}, витрати {outflow}, разом {net}'**
  String operationsTotalsLine(
    String currency,
    String inflow,
    String outflow,
    String net,
  );

  /// Операції totals bar: all currencies converted into the display currency.
  ///
  /// In uk, this message translates to:
  /// **'Усього: надходження {inflow}, витрати {outflow}, разом {net}'**
  String operationsTotalsDisplay(String inflow, String outflow, String net);

  /// Connected account: the provider reported more than the ledger balance by the difference.
  ///
  /// In uk, this message translates to:
  /// **'Банк: {reported} · у банку на {difference} більше'**
  String moneyAccountReportedMore(String reported, String difference);

  /// Connected account: the provider reported less than the ledger balance by the difference.
  ///
  /// In uk, this message translates to:
  /// **'Банк: {reported} · у банку на {difference} менше'**
  String moneyAccountReportedLess(String reported, String difference);

  /// Connected account: the provider's balance matches the ledger.
  ///
  /// In uk, this message translates to:
  /// **'Банк: {reported} · збігається з обліком'**
  String moneyAccountReportedMatch(String reported);

  /// Analytics: a FOP turnover bar title, the profile and its tax group.
  ///
  /// In uk, this message translates to:
  /// **'{name} · {regime}'**
  String analyticsFopTitle(String name, String regime);

  /// Overview: the header of the dashboard widgets.
  ///
  /// In uk, this message translates to:
  /// **'Віджети'**
  String get dashboardWidgets;

  /// Overview: the button that opens the widget edit mode.
  ///
  /// In uk, this message translates to:
  /// **'Налаштувати віджети'**
  String get dashboardEdit;

  /// Overview: the button that closes the widget edit mode.
  ///
  /// In uk, this message translates to:
  /// **'Готово'**
  String get dashboardDone;

  /// Overview edit mode: the button and sheet title to add a widget.
  ///
  /// In uk, this message translates to:
  /// **'Додати віджет'**
  String get dashboardAdd;

  /// Overview edit mode: removes the widget.
  ///
  /// In uk, this message translates to:
  /// **'Прибрати: {name}'**
  String dashboardRemove(String name);

  /// Overview edit mode: moves the widget one place up.
  ///
  /// In uk, this message translates to:
  /// **'Вище: {name}'**
  String dashboardMoveUp(String name);

  /// Overview edit mode: moves the widget one place down.
  ///
  /// In uk, this message translates to:
  /// **'Нижче: {name}'**
  String dashboardMoveDown(String name);

  /// Overview: the layout changed elsewhere (412) and was reloaded.
  ///
  /// In uk, this message translates to:
  /// **'Віджети змінено в іншому місці. Показано нову версію — повторіть зміну.'**
  String get dashboardConflict;

  /// Overview: the layout of the scope is empty.
  ///
  /// In uk, this message translates to:
  /// **'Віджетів немає. Додайте їх у налаштуваннях віджетів.'**
  String get dashboardEmpty;

  /// Widget title: the structure of the portfolio.
  ///
  /// In uk, this message translates to:
  /// **'Структура портфеля'**
  String get dashboardPortfolio;

  /// Widget title: postings waiting for reconciliation.
  ///
  /// In uk, this message translates to:
  /// **'Незвірене'**
  String get dashboardUnreconciled;

  /// Widget title: the status of the connections.
  ///
  /// In uk, this message translates to:
  /// **'Підключення'**
  String get dashboardConnections;

  /// Widget period: the current month up to today.
  ///
  /// In uk, this message translates to:
  /// **'цей місяць'**
  String get dashboardPeriodMonth;

  /// Widget period: three calendar months up to today.
  ///
  /// In uk, this message translates to:
  /// **'3 місяці'**
  String get dashboardPeriodQuarter;

  /// Widget period: twelve calendar months up to today.
  ///
  /// In uk, this message translates to:
  /// **'12 місяців'**
  String get dashboardPeriodYear;

  /// Widget title with its period.
  ///
  /// In uk, this message translates to:
  /// **'{title} · {period}'**
  String dashboardTitlePeriod(String title, String period);

  /// Unreconciled widget: how many postings wait; may read 200+.
  ///
  /// In uk, this message translates to:
  /// **'Чекають звірки: {count}'**
  String dashboardUnreconciledCount(String count);

  /// Unreconciled widget: nothing waits.
  ///
  /// In uk, this message translates to:
  /// **'Усе звірено'**
  String get dashboardUnreconciledNone;

  /// Widget: the link to the full screen.
  ///
  /// In uk, this message translates to:
  /// **'Відкрити'**
  String get dashboardOpen;

  /// Connections widget: counts by status.
  ///
  /// In uk, this message translates to:
  /// **'Працюють: {active} · Потребують уваги: {attention}'**
  String dashboardConnectionsSummary(String active, String attention);

  /// Connections widget: the user has none.
  ///
  /// In uk, this message translates to:
  /// **'Підключень немає'**
  String get dashboardConnectionsNone;

  /// Screen reader summary of one widget.
  ///
  /// In uk, this message translates to:
  /// **'Віджет «{title}»: {summary}'**
  String dashboardWidgetLabel(String title, String summary);

  /// Categories widget: screen reader summary.
  ///
  /// In uk, this message translates to:
  /// **'Найбільші витрати: {name}, {amount}'**
  String dashboardCategoriesSummary(String name, String amount);

  /// Latest operations widget: screen reader summary.
  ///
  /// In uk, this message translates to:
  /// **'Операцій: {count}'**
  String dashboardRecentSummary(String count);

  /// Notifications screen: section of per-kind switches.
  ///
  /// In uk, this message translates to:
  /// **'Що надсилати'**
  String get notificationsKinds;

  /// Notifications screen: switch for connection problems.
  ///
  /// In uk, this message translates to:
  /// **'Підключення потребує уваги'**
  String get notificationsConnectionAttention;

  /// Notifications screen: switch for the FOP limit.
  ///
  /// In uk, this message translates to:
  /// **'Ліміт доходу ФОП'**
  String get notificationsFopLimit;

  /// Notifications screen: switch for large inflows.
  ///
  /// In uk, this message translates to:
  /// **'Велике надходження'**
  String get notificationsLargeInflow;

  /// Notifications screen: switch for finished exports.
  ///
  /// In uk, this message translates to:
  /// **'Експорт готовий'**
  String get notificationsExportReady;

  /// Notifications screen: threshold section.
  ///
  /// In uk, this message translates to:
  /// **'Поріг великого надходження'**
  String get notificationsThreshold;

  /// Notifications screen: threshold amount field.
  ///
  /// In uk, this message translates to:
  /// **'Сума'**
  String get notificationsThresholdAmount;

  /// Notifications screen: threshold currency picker.
  ///
  /// In uk, this message translates to:
  /// **'Валюта'**
  String get notificationsThresholdCurrency;

  /// Notifications screen: helper under the threshold amount.
  ///
  /// In uk, this message translates to:
  /// **'Порожньо — без порогу'**
  String get notificationsThresholdHint;

  /// Notifications screen: threshold amount is not valid.
  ///
  /// In uk, this message translates to:
  /// **'Додатне число, не більше двох знаків після крапки, наприклад 5000.50'**
  String get notificationsThresholdInvalid;

  /// Notifications screen: the saved threshold.
  ///
  /// In uk, this message translates to:
  /// **'Поточний поріг: {amount}'**
  String notificationsThresholdCurrent(String amount);

  /// Notifications screen: 412 on save.
  ///
  /// In uk, this message translates to:
  /// **'Налаштування змінено в іншому місці. Дані оновлено — внесіть зміни ще раз.'**
  String get notificationsConflict;

  /// Notifications screen: no push permission.
  ///
  /// In uk, this message translates to:
  /// **'Push-сповіщення на цьому пристрої не дозволені. Події все одно з’являться у застосунку.'**
  String get notificationsPushOff;

  /// Notifications screen: asks for push permission.
  ///
  /// In uk, this message translates to:
  /// **'Дозволити сповіщення'**
  String get notificationsPushAllow;

  /// Notifications screen: the build has no push channel.
  ///
  /// In uk, this message translates to:
  /// **'На цьому пристрої push-сповіщень немає. Події з’являться у застосунку.'**
  String get notificationsPushUnavailable;

  /// Inbox: nothing to show.
  ///
  /// In uk, this message translates to:
  /// **'Сповіщень поки немає'**
  String get inboxEmpty;

  /// Inbox: marks every notification read.
  ///
  /// In uk, this message translates to:
  /// **'Прочитати все'**
  String get inboxReadAll;

  /// Inbox row and banner: screen-reader name of an unread notification; the title comes from the server.
  ///
  /// In uk, this message translates to:
  /// **'Непрочитане: {title}'**
  String inboxUnreadItem(String title);

  /// Ще tab and inbox entry: screen-reader name with how many notifications are unread.
  ///
  /// In uk, this message translates to:
  /// **'{name}, {count, plural, one{{count} непрочитане} few{{count} непрочитані} many{{count} непрочитаних} other{{count} непрочитаного}}'**
  String inboxUnreadLabel(String name, int count);

  /// In-app banner: screen-reader name of a new notification; title and body come from the server.
  ///
  /// In uk, this message translates to:
  /// **'Нове сповіщення: {title}\n{body}'**
  String inboxBannerLabel(String title, String body);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
