// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Fynona';

  @override
  String get navOverview => 'Overview';

  @override
  String get navOperations => 'Operations';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navMore => 'More';

  @override
  String get navLandmark => 'Main navigation';

  @override
  String get profileAll => 'All profiles';

  @override
  String profileSwitcherLabel(String name) {
    return 'Profile: $name. Change profile';
  }

  @override
  String get profileSheetTitle => 'Profile';

  @override
  String get moreProfiles => 'Profiles';

  @override
  String get moreConnections => 'Connections and accounts';

  @override
  String get moreCategories => 'Categories and rules';

  @override
  String get moreReconciliation => 'Reconciliation';

  @override
  String get moreInvestments => 'Investments';

  @override
  String get moreExports => 'Exports';

  @override
  String get exportsEmpty => 'No exports yet.';

  @override
  String exportRowTitle(String format, String created) {
    return '$format · $created';
  }

  @override
  String get exportsNew => 'New export';

  @override
  String get exportAction => 'Export';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportProfile => 'Profile';

  @override
  String get exportProfileAll => 'All profiles';

  @override
  String exportFormatLocked(String format) {
    return '$format: not on your plan';
  }

  @override
  String get exportStatusQueued => 'Queued';

  @override
  String get exportStatusRunning => 'Preparing the file…';

  @override
  String exportStatusReady(int rows) {
    return 'Ready, rows: $rows';
  }

  @override
  String get exportTooLarge =>
      'Too many transactions: over 50,000. Narrow the period or the filters.';

  @override
  String get exportFailed => 'The file could not be prepared. Try again.';

  @override
  String get exportGone => 'The file is no longer kept. Start a new export.';

  @override
  String get exportStarted =>
      'Export started: the file will appear in the list.';

  @override
  String get moreSubscription => 'Subscription';

  @override
  String get moreSecurity => 'Security';

  @override
  String get moreNotifications => 'Notifications';

  @override
  String get moreNotificationSettings => 'Notification settings';

  @override
  String get moreAbout => 'About';

  @override
  String get moreAppearance => 'Appearance';

  @override
  String get settingsNoGlass => 'No glass';

  @override
  String get settingsNoGlassHint => 'Opaque bars instead of blur';

  @override
  String get settingsHighContrast => 'High contrast';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get connectionLost => 'No connection to the server';

  @override
  String get appOutdatedTitle => 'The app is out of date';

  @override
  String get appOutdatedMessage => 'Update the app to keep using it.';

  @override
  String get appOutdatedReload => 'Reload';

  @override
  String get serverBehindTitle => 'The service is updating';

  @override
  String get serverBehindMessage => 'Please try again later.';

  @override
  String get serverBehindRetry => 'Try again';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authNewPassword => 'New password (at least 8 characters)';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authSignInAction => 'Sign in';

  @override
  String get authSignUpTitle => 'Create an account';

  @override
  String get authSignUpAction => 'Sign up';

  @override
  String get authToSignUp => 'No account? Sign up';

  @override
  String get authToSignIn => 'Have an account? Sign in';

  @override
  String get authBackToSignIn => 'Back to sign in';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authPasskeySignIn => 'Sign in with a passkey';

  @override
  String get authAppleSignIn => 'Sign in with Apple';

  @override
  String get authGoogleSignIn => 'Sign in with Google';

  @override
  String get authSoon => 'Coming soon';

  @override
  String get authPasskeyFailed => 'Could not sign in with a passkey';

  @override
  String get authInvalidCredentials => 'Wrong email or password';

  @override
  String get authEmailUnverified =>
      'Confirm your email with the link we sent first';

  @override
  String get authAccountBlocked => 'This account is blocked. Contact support';

  @override
  String get authRateLimited => 'Too many attempts. Try again later';

  @override
  String get authNetworkError => 'No connection to the server. Try again';

  @override
  String get authUnknownError => 'Something went wrong. Try again';

  @override
  String get authEmailInvalid => 'Enter an email address';

  @override
  String get authPasswordRequired => 'Enter your password';

  @override
  String get authPasswordTooShort => 'At least 8 characters';

  @override
  String get authVerifyPendingTitle => 'Check your email';

  @override
  String authVerifyPendingMessage(String email) {
    return 'We sent an email to $email with the next step of signing up.';
  }

  @override
  String get authVerifyPendingInvite =>
      'If sign-up here is by invitation only, the email explains what to do next.';

  @override
  String get authVerifyPendingHint =>
      'No email? Check your inbox and spam folder, or send the email again.';

  @override
  String get authResendAction => 'Send the email again';

  @override
  String authResendCountdown(int seconds) {
    return 'You can send it again in $seconds s';
  }

  @override
  String get authResendSent =>
      'If this address still needs confirming, we have sent a new email to it. Earlier links no longer work.';

  @override
  String get authSignUpAgain => 'Sign up again';

  @override
  String get authVerifyTitle => 'Email confirmation';

  @override
  String get authVerifyDone => 'Your email is confirmed. You can sign in now';

  @override
  String get authLinkInvalid => 'This link is invalid or has expired';

  @override
  String get authForgotTitle => 'Reset your password';

  @override
  String get authForgotSend => 'Send link';

  @override
  String get authForgotSent =>
      'If an account with this email exists, we sent it a link to set a new password.';

  @override
  String get authResetTitle => 'New password';

  @override
  String get authResetAction => 'Save password';

  @override
  String get authResetDone =>
      'Your password is changed. Sign in with the new one';

  @override
  String get authMfaTitle => 'Two-step verification';

  @override
  String get authMfaCode => 'Code from your authenticator app';

  @override
  String get authMfaRecoveryCode => 'Recovery code';

  @override
  String get authMfaUseRecovery => 'Use a recovery code';

  @override
  String get authMfaUseCode => 'Use an authenticator code';

  @override
  String get authMfaCodeInvalid => 'Enter 6 digits';

  @override
  String get authMfaInvalid => 'Wrong code';

  @override
  String get authMfaExpired => 'Time is up. Sign in again';

  @override
  String get authMfaAction => 'Confirm';

  @override
  String get authLoading => 'Restoring your session';

  @override
  String get authSignOut => 'Sign out';

  @override
  String get moreAccount => 'Account';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonCopied => 'Copied';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonDone => 'Done';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSave => 'Save';

  @override
  String commonSavedTo(String where) {
    return 'Saved: $where';
  }

  @override
  String get commonSaveFailed => 'Couldn\'t save the file';

  @override
  String get securitySessions => 'Sessions';

  @override
  String get securitySessionThisDevice => 'This device';

  @override
  String get securitySessionUnknownDevice => 'Unknown device';

  @override
  String securitySessionLastUsed(String date) {
    return 'last used $date';
  }

  @override
  String get securitySessionRevoke => 'End session';

  @override
  String get securitySessionsRevokeOthers => 'Sign out other devices';

  @override
  String get securitySessionsRevokeOthersConfirm =>
      'End every session but this one? Other devices will have to sign in again.';

  @override
  String get securityTotp => 'Two-factor authentication';

  @override
  String get securityTotpOff => 'Off';

  @override
  String get securityTotpOffHint =>
      'A code from an authenticator app at sign-in';

  @override
  String get securityTotpOn => 'On';

  @override
  String securityRecoveryCodesLeft(int count) {
    return 'Recovery codes left: $count';
  }

  @override
  String get securityTotpEnable => 'Turn on';

  @override
  String get securityTotpDisable => 'Turn off 2FA';

  @override
  String get securityTotpDisableConfirm =>
      'Sign-in will need only the password again. Confirm with a code from the app or your password.';

  @override
  String get securityTotpOrPassword => 'Or your password';

  @override
  String get securityTotpRegenerate => 'New recovery codes';

  @override
  String get securityTotpRegenerateHint =>
      'The old codes stop working. Enter a code from the app.';

  @override
  String get securityTotpCode => 'Code from the app';

  @override
  String get securityTotpCodeInvalid => 'Six digits';

  @override
  String get securityPasskeys => 'Passkeys';

  @override
  String get securityPasskeysEmpty => 'No passkeys yet';

  @override
  String get securityPasskeyAdd => 'Add a passkey';

  @override
  String get securityPasskeyName => 'Name, e.g. MacBook';

  @override
  String securityPasskeyCreated(String date) {
    return 'Added $date';
  }

  @override
  String securityPasskeyDeleteConfirm(String name) {
    return 'Delete the passkey “$name”? It will no longer sign you in.';
  }

  @override
  String get totpSetupTitle => 'Turn on 2FA';

  @override
  String get totpSetupScan =>
      'Scan the QR code with an authenticator app or enter the key by hand, then enter the code it shows.';

  @override
  String get totpSetupQrLabel => 'QR code for the authenticator app';

  @override
  String get totpSetupManualKey => 'Key for manual entry';

  @override
  String get recoveryCodesTitle => 'Recovery codes';

  @override
  String get recoveryCodesHint =>
      'Keep these codes somewhere safe: each one signs you in once without your phone. They will not be shown again.';

  @override
  String get accountProfile => 'Profile';

  @override
  String get accountDisplayName => 'Display name';

  @override
  String get accountLocale => 'Language';

  @override
  String get accountCurrency => 'Display currency';

  @override
  String get accountCurrencyInvalid => 'A three-letter currency code, e.g. UAH';

  @override
  String get accountSaved => 'Saved';

  @override
  String get accountConflict =>
      'The account changed elsewhere. It is reloaded; make your changes again.';

  @override
  String get accountEmail => 'Email';

  @override
  String accountEmailPending(String email) {
    return 'Awaiting confirmation: $email. Open the link in the email.';
  }

  @override
  String get accountEmailChange => 'Change email';

  @override
  String get accountEmailNew => 'New email';

  @override
  String get accountReauthHint =>
      'Confirm it\'s you: your password and, with 2FA on, a code or a recovery code.';

  @override
  String get accountReauthCode => '2FA code or recovery code';

  @override
  String get accountExport => 'Export your data';

  @override
  String get accountExportHint => 'An archive of all your data as JSON.';

  @override
  String get accountExportStart => 'Start export';

  @override
  String get accountExportPending => 'Preparing the archive…';

  @override
  String get accountExportReady => 'The archive is ready';

  @override
  String accountExportReadyUntil(String date) {
    return 'The archive is ready until $date';
  }

  @override
  String get accountExportDownload => 'Download';

  @override
  String get accountExportFailed => 'The export failed. Try again.';

  @override
  String get accountExportExpired =>
      'The archive is no longer available. Start a new export.';

  @override
  String get accountDanger => 'Account deletion';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteWarning =>
      'The account and all its data are deleted for good. This cannot be undone.';

  @override
  String accountDeleteType(String email) {
    return 'To confirm, type $email';
  }

  @override
  String get languageUk => 'Українська';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String subscriptionPlan(String name) {
    return 'Plan: $name';
  }

  @override
  String get subscriptionEntitlements => 'What\'s included';

  @override
  String get entitlementProfilesMax => 'Profiles';

  @override
  String get entitlementConnectionsMax => 'Connections';

  @override
  String get entitlementConnectorsBusiness => 'Business connectors';

  @override
  String get entitlementHistoryMonths => 'History, months';

  @override
  String get entitlementSyncMinInterval => 'Sync at most every';

  @override
  String get entitlementExports => 'Export formats';

  @override
  String get entitlementAiAnalyses => 'AI analyses per month';

  @override
  String get entitlementInvestmentsRebalance => 'Portfolio rebalancing';

  @override
  String get entitlementUnlimited => 'Unlimited';

  @override
  String get entitlementYes => 'Yes';

  @override
  String get entitlementNo => 'No';

  @override
  String entitlementMinutes(int count) {
    return '$count min';
  }

  @override
  String get planOfferTitle => 'Your plan\'s limit is reached';

  @override
  String planOfferMessage(String entitlement) {
    return 'Your plan has no more “$entitlement”. The plans below give more.';
  }

  @override
  String get planOfferMessageUnknown => 'This action is not part of your plan.';

  @override
  String get planOfferSeePlans => 'My plan';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonArchive => 'Archive';

  @override
  String get commonUnarchive => 'Unarchive';

  @override
  String get commonArchived => 'Archived';

  @override
  String get commonName => 'Name';

  @override
  String get commonNameRequired => 'Enter a name';

  @override
  String commonActions(String name) {
    return 'Actions: $name';
  }

  @override
  String get commonConflict =>
      'This was changed elsewhere. The new version is shown — try again.';

  @override
  String get commonPlanLimit => 'Your plan\'s limit is reached';

  @override
  String get profilesEmpty => 'No profiles yet';

  @override
  String get profilesSelectHint => 'Choose a profile from the list';

  @override
  String get profileCreate => 'New profile';

  @override
  String get profileTemplate => 'Template';

  @override
  String get templatePersonal => 'Personal';

  @override
  String get templateFop => 'Sole proprietor';

  @override
  String get templateTov => 'Company';

  @override
  String get templateInvestment => 'Investments';

  @override
  String profileSummary(String template, String currency) {
    return '$template · $currency';
  }

  @override
  String profileDeleteConfirm(String name) {
    return 'Delete the profile “$name” with all its accounts, operations and regimes? This cannot be undone.';
  }

  @override
  String get regimesTitle => 'Tax regime';

  @override
  String get regimesEmpty => 'No regime set yet';

  @override
  String get regimeChange => 'Change the regime from a date';

  @override
  String get regimeField => 'Regime';

  @override
  String get regimeVatPayer => 'VAT payer';

  @override
  String get regimeFrom => 'Effective from (YYYY-MM-DD)';

  @override
  String get regimePickDate => 'Pick a date';

  @override
  String get regimeDateInvalid => 'A date as YYYY-MM-DD';

  @override
  String regimeInterval(String from, String to) {
    return '$from — $to';
  }

  @override
  String regimeOpen(String from) {
    return 'since $from';
  }

  @override
  String get regimeVatYes => 'VAT payer';

  @override
  String get regimeVatNo => 'no VAT';

  @override
  String get regimeFopG1 => 'Sole proprietor, group 1';

  @override
  String get regimeFopG2 => 'Sole proprietor, group 2';

  @override
  String get regimeFopG3 => 'Sole proprietor, group 3';

  @override
  String get regimeFopG4 => 'Sole proprietor, group 4';

  @override
  String get regimeFopGeneral => 'Sole proprietor, general system';

  @override
  String get regimeTovG3 => 'Company, group 3';

  @override
  String get regimeTovGeneral => 'Company, general system';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountsEmpty => 'No accounts yet';

  @override
  String get moneyAccountCreate => 'New account';

  @override
  String get moneyAccountKind => 'Kind';

  @override
  String get kindBank => 'Bank account';

  @override
  String get kindCard => 'Card';

  @override
  String get kindCash => 'Cash';

  @override
  String get kindBrokerCash => 'Brokerage account';

  @override
  String get kindWallet => 'Wallet';

  @override
  String get moneyAccountCurrency => 'Currency';

  @override
  String get moneyAccountCurrencyInvalid =>
      'Currency code: 2–16 capital Latin letters or digits';

  @override
  String get moneyAccountOpening => 'Opening balance (optional)';

  @override
  String get moneyAccountOpeningInvalid => 'A number, e.g. 1250.50';

  @override
  String moneyAccountDeleteConfirm(String name) {
    return 'Delete the account “$name” with all its operations? This cannot be undone.';
  }

  @override
  String moneyAccountBalanceLabel(String balance) {
    return 'Balance: $balance';
  }

  @override
  String get moneyAccountMoreCurrencies => 'Other currencies of the account';

  @override
  String get moneyAccountCurrencies => 'Currencies';

  @override
  String moneyAccountPrimaryCurrency(String currency) {
    return 'The primary currency $currency always stays';
  }

  @override
  String get moneyAccountCommodityInUse =>
      'This currency cannot be removed: the account has operations in it.';

  @override
  String get moneyAccountExchange => 'Currency exchange';

  @override
  String get exchangeFromCurrency => 'I give';

  @override
  String get exchangeFromAmount => 'Amount out';

  @override
  String get exchangeToCurrency => 'I get';

  @override
  String get exchangeToAmount => 'Amount in';

  @override
  String get exchangeSameCurrency => 'Choose two different currencies';

  @override
  String get operationsFilterNone => 'All operations · Filters';

  @override
  String operationsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '$count filter',
    );
    return '$_temp0';
  }

  @override
  String get operationsFilters => 'Filters';

  @override
  String get operationsFilterAny => 'Any';

  @override
  String get operationsFilterDates => 'Dates';

  @override
  String operationsFilterInterval(String from, String to) {
    return '$from – $to';
  }

  @override
  String get operationsFilterClearDates => 'Clear dates';

  @override
  String get operationsFilterReset => 'Reset';

  @override
  String get operationsFilterApply => 'Apply';

  @override
  String get operationsSelectHint => 'Choose an operation';

  @override
  String get operationsEmpty => 'No operations';

  @override
  String get operationCreate => 'New operation';

  @override
  String get operationEdit => 'Edit';

  @override
  String get operationTitle => 'Operation';

  @override
  String get operationPending => 'Pending';

  @override
  String get operationNoValue => '—';

  @override
  String operationAmountLabel(String amount) {
    return 'Amount: $amount';
  }

  @override
  String get operationAccount => 'Account';

  @override
  String get operationAccountRequired => 'Choose an account';

  @override
  String get operationCategory => 'Category';

  @override
  String get operationCategoryAuto => 'By the rules';

  @override
  String get operationCounterparty => 'Counterparty';

  @override
  String get operationDescription => 'Description';

  @override
  String get operationNote => 'Note';

  @override
  String get operationSource => 'Source';

  @override
  String get operationSourceManual => 'Manual entry';

  @override
  String get operationKind => 'Kind';

  @override
  String get operationAmount => 'Amount';

  @override
  String get operationAmountInvalid => 'A positive number, e.g. 120.50';

  @override
  String get operationDate => 'Date (YYYY-MM-DD)';

  @override
  String get operationDeleteConfirm =>
      'Delete the operation? This cannot be undone.';

  @override
  String get operationReadOnlyHint =>
      'The amount of an operation from a connection cannot change; category and note can.';

  @override
  String get operationKindIncome => 'Income';

  @override
  String get operationKindExpense => 'Expense';

  @override
  String get operationKindTransfer => 'Transfer';

  @override
  String get operationKindTrade => 'Trade';

  @override
  String get operationKindFee => 'Fee';

  @override
  String get operationKindAdjustment => 'Adjustment';

  @override
  String get categorySourceUser => 'chosen by you';

  @override
  String get categorySourceRule => 'by a rule';

  @override
  String get categorySourceConnector => 'by the MCC';

  @override
  String get categorySourceDefault => 'not sorted';

  @override
  String get categorySourceNone => 'no category';

  @override
  String categoriesOfProfile(String name) {
    return 'Categories: $name';
  }

  @override
  String rulesOfProfile(String name) {
    return 'Rules: $name';
  }

  @override
  String get categoriesEmpty => 'No categories';

  @override
  String get categorySystem => 'system';

  @override
  String get categoryCreate => 'New category';

  @override
  String categoryCreateIn(String name) {
    return 'New category in “$name”';
  }

  @override
  String get categoryAddChild => 'Add a subcategory';

  @override
  String categoryDeleteConfirm(String name) {
    return 'Delete the category “$name”? Its operations move to its parent and its rules are deleted.';
  }

  @override
  String get rulesEmpty => 'No rules';

  @override
  String get ruleCreate => 'New rule';

  @override
  String get ruleEdit => 'Edit the rule';

  @override
  String get ruleApply => 'Apply to past';

  @override
  String ruleApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations changed',
      one: '$count operation changed',
    );
    return '$_temp0';
  }

  @override
  String get ruleDeleteConfirm => 'Delete the rule? Categories it gave stay.';

  @override
  String get ruleCategory => 'Target category';

  @override
  String get ruleCategoryRequired => 'Choose a category';

  @override
  String get ruleCounterparty => 'Counterparty';

  @override
  String get ruleMcc => 'MCC';

  @override
  String get ruleMccInvalid => 'Four digits';

  @override
  String get ruleDescription => 'Description contains';

  @override
  String get ruleMatchRequired => 'Set at least one criterion';

  @override
  String get rulePriority => 'Priority';

  @override
  String get rulePriorityHint => 'A lower number is tried first';

  @override
  String get rulePriorityInvalid => 'A whole number';

  @override
  String ruleCounterpartyIs(String value) {
    return 'counterparty “$value”';
  }

  @override
  String ruleMccIs(String value) {
    return 'MCC $value';
  }

  @override
  String ruleDescriptionHas(String value) {
    return 'description has “$value”';
  }

  @override
  String ruleAccountIs(String value) {
    return 'account “$value”';
  }

  @override
  String rulePriorityIs(int value) {
    return 'priority $value';
  }

  @override
  String get overviewCapital => 'Capital';

  @override
  String overviewCapitalLabel(String amount) {
    return 'Capital: $amount';
  }

  @override
  String overviewRatesDate(String date) {
    return 'At NBU rates of $date';
  }

  @override
  String get overviewRatesUnavailable =>
      'Rates are unavailable right now, so there is no total. Below are the account balances in their own currencies.';

  @override
  String get overviewRecent => 'Recent operations';

  @override
  String get overviewAllOperations => 'All';

  @override
  String get moreTransfers => 'Transfers';

  @override
  String get linksSuggestedOnly => 'Suggestions only';

  @override
  String get linksEmpty => 'No transfers.';

  @override
  String get linksNone => 'Not linked to other operations.';

  @override
  String get linkKindProfitWithdrawal => 'Profit withdrawal';

  @override
  String get linkKindDividends => 'Dividends';

  @override
  String get linkKindSalary => 'Salary';

  @override
  String get linkKindOther => 'Other';

  @override
  String get linkStatusSuggested => 'Suggested';

  @override
  String get linkStatusAuto => 'Linked automatically';

  @override
  String get linkStatusConfirmed => 'Confirmed';

  @override
  String get linkStatusRejected => 'Rejected';

  @override
  String get linkStatusBroken => 'Broken';

  @override
  String get linkTypeTransfer => 'Transfer between accounts';

  @override
  String get linkTypeInterProfile => 'Between profiles';

  @override
  String get linkConfirm => 'Confirm';

  @override
  String get linkReject => 'Reject';

  @override
  String get linkBreak => 'Break';

  @override
  String get linkBreakConfirm =>
      'Break the link? The operations go back to their categories.';

  @override
  String get linkActions => 'Actions';

  @override
  String get linkCreateTitle => 'Transfer between profiles';

  @override
  String get linkCreate => 'Link with another profile';

  @override
  String get linkProfile => 'Profile';

  @override
  String get linkProfileRequired => 'Choose a profile';

  @override
  String get linkOperation => 'Operation';

  @override
  String get linkOperationRequired => 'Choose an operation';

  @override
  String get linkKind => 'Kind';

  @override
  String get linkKindRequired => 'Choose a kind';

  @override
  String get reconciliationScopeAll => 'All accounts';

  @override
  String get reconciliationScopeInTransit => 'In transit';

  @override
  String get reconciliationScopeAcquiring => 'Acquiring settlements';

  @override
  String get reconciliationScopeInterProfile =>
      'Settlements with other profiles';

  @override
  String get reconciliationEmpty => 'Everything is reconciled.';

  @override
  String reconciliationAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String get importTitle => 'Import a statement';

  @override
  String get importExpired => 'The preview has expired. Upload the file again.';

  @override
  String get importNoAccounts =>
      'Import works only for a manual account. Create one in Profiles.';

  @override
  String get importFormat => 'Format';

  @override
  String get importFormatCsv => 'CSV';

  @override
  String get importFormatPrivat24 => 'Privat24 statement (XLSX)';

  @override
  String get importPick => 'Choose file';

  @override
  String get importNoFile => 'No file chosen';

  @override
  String get importUpload => 'Read';

  @override
  String importCounts(int newCount, int duplicate, int invalid) {
    return 'New: $newCount · duplicates: $duplicate · invalid: $invalid';
  }

  @override
  String get importRows => 'Rows';

  @override
  String importPost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Post $count operations',
      one: 'Post $count operation',
    );
    return '$_temp0';
  }

  @override
  String get importMapping => 'File columns';

  @override
  String get importColumnNone => '—';

  @override
  String get importReread => 'Read again';

  @override
  String get importColumnDate => 'Date';

  @override
  String get importColumnAmount => 'Amount';

  @override
  String get importColumnDebit => 'Debit';

  @override
  String get importColumnCredit => 'Credit';

  @override
  String get importColumnCurrency => 'Currency';

  @override
  String get importColumnDescription => 'Description';

  @override
  String get importColumnCounterparty => 'Counterparty';

  @override
  String get importColumnExternalId => 'Bank operation id';

  @override
  String get importStatusNew => 'New';

  @override
  String get importStatusDuplicate => 'Duplicate';

  @override
  String get importStatusInvalid => 'Invalid';

  @override
  String get importReasonDateMissing => 'no date';

  @override
  String get importReasonDateInvalid => 'unreadable date';

  @override
  String get importReasonAmountMissing => 'no amount';

  @override
  String get importReasonAmountInvalid => 'unreadable amount';

  @override
  String get importReasonAmountZero => 'zero amount';

  @override
  String get importReasonDebitAndCredit => 'both debit and credit';

  @override
  String get importReasonCurrencyInvalid => 'unknown currency';

  @override
  String get importReasonCurrencyMismatch =>
      'currency differs from the account';

  @override
  String get importReasonCurrencyMissing => 'no currency in the row';

  @override
  String get importCurrency => 'Currency of the rows';

  @override
  String get importCurrencyFromFile => 'From the file\'s “Currency” column';

  @override
  String get importReasonScaleExceeded => 'too many decimals';

  @override
  String get importReasonMappingIncomplete => 'date or amount column not set';

  @override
  String get importReasonAlreadyImported => 'already in the account';

  @override
  String get importReasonRepeatedInFile => 'repeated in the file';

  @override
  String importLine(int line) {
    return 'line $line';
  }

  @override
  String importPosted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Posted $count operations',
      one: 'Posted $count operation',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(int duplicate, int invalid) {
    return 'Skipped duplicates: $duplicate, invalid: $invalid';
  }

  @override
  String get importToOperations => 'To operations';

  @override
  String get connectionsAdd => 'Connect a bank';

  @override
  String get connectionsEmpty => 'No connections yet.';

  @override
  String get connectionsSelectHint => 'Choose a connection on the left.';

  @override
  String get connectionsCatalogTitle => 'Choose a provider';

  @override
  String get connectionsCatalogEmpty => 'The server offers no providers yet.';

  @override
  String connectTitle(String name) {
    return 'Connect $name';
  }

  @override
  String get connectToken => 'Token';

  @override
  String get connectRequestId => 'Request ID';

  @override
  String get connectAddress => 'Public address';

  @override
  String get connectFieldRequired => 'Fill in this field';

  @override
  String get connectHintToken =>
      'Create an access token in the provider\'s account and paste it here. It is stored only encrypted on the server.';

  @override
  String get connectHintTokenRequestId =>
      'Paste the token and the request ID from the provider\'s account. They are stored only encrypted on the server.';

  @override
  String get connectHintAddress =>
      'Paste the wallet\'s public address: it only allows reading data.';

  @override
  String get connectKindUnsupported =>
      'This app version cannot connect this provider. Update the app.';

  @override
  String get connectSubmit => 'Connect';

  @override
  String get connectionMark => 'connected';

  @override
  String get assignTitle => 'Connection accounts';

  @override
  String get assignHint => 'Choose a profile for each account or leave it out.';

  @override
  String get assignIgnore => 'Leave out';

  @override
  String assignProfileFor(String name) {
    return 'Profile for “$name”';
  }

  @override
  String get assignNone => 'The provider found no accounts.';

  @override
  String get assignEdit => 'Accounts';

  @override
  String get connectionStatusActive => 'Working';

  @override
  String get connectionStatusActiveHint => 'Operations arrive automatically.';

  @override
  String get connectionStatusNeedsReauth => 'Sign-in needed again';

  @override
  String get connectionStatusNeedsReauthHint =>
      'The provider refused the credentials. Syncing has stopped until you connect again.';

  @override
  String get connectionStatusRateLimited => 'The provider asks to wait';

  @override
  String get connectionStatusRateLimitedHint =>
      'The next sync starts as soon as the provider allows it.';

  @override
  String get connectionStatusError => 'Sync error';

  @override
  String get connectionStatusErrorHint =>
      'The last sync failed. Try syncing again.';

  @override
  String get connectionStatusDisabled => 'Disabled';

  @override
  String get connectionStatusDisabledHint =>
      'The connection is disabled; no operations arrive.';

  @override
  String get connectionStatusUnknownHint =>
      'This app version does not know this state.';

  @override
  String get connectionReauth => 'Enter credentials again';

  @override
  String get connectionSync => 'Sync';

  @override
  String connectionLastSync(String when) {
    return 'Last sync: $when';
  }

  @override
  String connectionNextSync(String when) {
    return 'Next sync: $when';
  }

  @override
  String get connectionNeverSynced => 'Not synced yet';

  @override
  String get syncQueued => 'Sync queued…';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String syncSucceeded(int posted, int duplicates) {
    return 'Synced. New operations: $posted, already there: $duplicates';
  }

  @override
  String syncFailed(String code) {
    return 'Sync failed ($code)';
  }

  @override
  String connectionDeleteTitle(String name) {
    return 'Delete the connection “$name”?';
  }

  @override
  String get connectionDeleteQuestion =>
      'What should happen to the loaded operations?';

  @override
  String get connectionDeleteKeep => 'Keep as archive';

  @override
  String get connectionDeleteKeepHint =>
      'The accounts and operations stay archived, read-only.';

  @override
  String get connectionDeleteAll => 'Delete together';

  @override
  String get connectionDeleteAllHint =>
      'The connection\'s accounts and all their operations are deleted.';

  @override
  String syncProgress(int fetched, int posted) {
    return 'Syncing… Operations fetched: $fetched, new: $posted';
  }

  @override
  String get reauthMismatchHint =>
      'These credentials belong to another customer of the bank, so they cannot be added to this connection. You can connect them as a new connection.';

  @override
  String get reauthConnectNew => 'New connection';

  @override
  String get connectHintPrivat24 =>
      'In Privat24 for business open «Інтеграція (Автоклієнт)» → «Підключити API». Under «Обмеження по сервісам» keep only «Отримання балансів і транзакцій за рахунками», so the token can only read. Paste the token here: it is stored only encrypted on the server.';

  @override
  String get connectHintMonobankQr =>
      'Create a token in the monobank business account (web.monobank.ua) and paste it here. Fynona only reads acquiring payments; the token is stored only encrypted on the server.';

  @override
  String get connectHintLicensePin =>
      'Enter the cash register\'s licence key and the cashier\'s PIN from the Checkbox account, or the cashier\'s login and password. Fynona only reads receipts; the credentials are stored only encrypted on the server.';

  @override
  String get connectByLicense => 'Key and PIN';

  @override
  String get connectByLogin => 'Login and password';

  @override
  String get connectLicenseKey => 'Cash register licence key';

  @override
  String get connectPinCode => 'Cashier PIN';

  @override
  String get connectLogin => 'Cashier login';

  @override
  String get connectPassword => 'Cashier password';

  @override
  String get connectTestMode => 'Test cash register';

  @override
  String get connectTestModeHint =>
      'Only for the provider\'s test environment: test receipts are loaded too.';

  @override
  String get acquiringTitle => 'Acquiring';

  @override
  String get acquiringGross => 'Payment amount';

  @override
  String get acquiringFee => 'Fee';

  @override
  String get acquiringNet => 'Paid out';

  @override
  String get acquiringRrn => 'RRN';

  @override
  String get acquiringApprovalCode => 'Approval code';

  @override
  String get acquiringQrDesk => 'QR cash desk';

  @override
  String get acquiringSettlement => 'Settlement';

  @override
  String get acquiringSettlementOpen => 'Open the settlement operation';

  @override
  String get acquiringUnsettled => 'Not paid out yet';

  @override
  String get linkTypeAcquiring => 'Acquiring settlement';

  @override
  String get linkLegOpen => 'Open the operation';

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get receiptTotal => 'Receipt total';

  @override
  String get receiptFiscalCode => 'Fiscal number';

  @override
  String get receiptPayments => 'Payments';

  @override
  String get receiptMethodCash => 'Cash';

  @override
  String get receiptMethodCard => 'Card';

  @override
  String get receiptTypeSell => 'Sale';

  @override
  String get receiptTypeReturn => 'Return';

  @override
  String get receiptTypeServiceIn => 'Service deposit';

  @override
  String get receiptTypeServiceOut => 'Service withdrawal';

  @override
  String get reconciliationScopeReceipts => 'Receipts without a payment';

  @override
  String get reconciliationReceiptsEmpty =>
      'Every card receipt has found its payment.';

  @override
  String get investmentsEmpty =>
      'No custody accounts yet. Add a broker account or a wallet in an investment profile.';

  @override
  String get investmentsSelectHint => 'Choose an account to see its holdings';

  @override
  String get investmentsConnected =>
      'Connected account: operations come from the source and can\'t be added by hand.';

  @override
  String get investmentsAddOperation => 'Add operation';

  @override
  String get investmentsHoldings => 'Holdings';

  @override
  String get investmentsHoldingsEmpty => 'No holdings yet.';

  @override
  String investmentsQuantity(String quantity) {
    return 'Quantity: $quantity';
  }

  @override
  String investmentsPrice(String price, String source, String date) {
    return 'Price: $price · $source, $date';
  }

  @override
  String get investmentsUnpriced => 'No price';

  @override
  String investmentsValue(String value) {
    return 'Value: $value';
  }

  @override
  String investmentsCostBasis(String cost) {
    return 'Cost basis: $cost';
  }

  @override
  String investmentsPnl(String pnl) {
    return 'Unrealized P&L: $pnl';
  }

  @override
  String get investmentsLots => 'Lots (FIFO)';

  @override
  String get investmentsLotsEmpty => 'No open lots.';

  @override
  String investmentsLot(
    String date,
    String quantity,
    String unitCost,
    String cost,
  ) {
    return '$date · $quantity × $unitCost = $cost';
  }

  @override
  String get investmentsSales => 'Sales';

  @override
  String investmentsSale(String date, String quantity, String proceeds) {
    return '$date · $quantity · proceeds $proceeds';
  }

  @override
  String investmentsRealized(String pnl) {
    return 'Realized P&L: $pnl';
  }

  @override
  String investmentsOversold(String quantity) {
    return 'Sold beyond the open lots: $quantity';
  }

  @override
  String get investmentsPrices => 'Price history';

  @override
  String get investmentsPricesEmpty => 'No prices yet.';

  @override
  String investmentsPriceRow(String date, String price, String source) {
    return '$date · $price · $source';
  }

  @override
  String get investmentsAddPrice => 'Add price';

  @override
  String get investmentsProviderPriced =>
      'A price source prices this instrument.';

  @override
  String get priceSourceManual => 'manual';

  @override
  String get priceSourceNbu => 'NBU';

  @override
  String get priceSourceGlobal => 'settings';

  @override
  String get priceSourceIdentity => 'currency';

  @override
  String get instrumentClassStock => 'Stocks';

  @override
  String get instrumentClassBond => 'Bonds';

  @override
  String get instrumentClassEtf => 'ETFs';

  @override
  String get instrumentClassFund => 'Funds';

  @override
  String get instrumentClassMetal => 'Metals';

  @override
  String get instrumentClassCrypto => 'Crypto';

  @override
  String get instrumentClassOther => 'Other';

  @override
  String get assetsMoney => 'Money';

  @override
  String get investmentTypeBuy => 'Buy';

  @override
  String get investmentTypeSell => 'Sell';

  @override
  String get investmentTypeDividend => 'Dividend';

  @override
  String get investmentTypeSplit => 'Split';

  @override
  String get investmentType => 'Type';

  @override
  String get investmentInstrument => 'Instrument';

  @override
  String get investmentInstrumentRequired => 'Choose an instrument';

  @override
  String get investmentQuantity => 'Quantity';

  @override
  String get investmentSplitQuantity => 'Change of quantity (signed)';

  @override
  String get investmentSplitInvalid => 'A signed number, e.g. 10 or -5';

  @override
  String get investmentAmount => 'Amount';

  @override
  String get investmentCommission => 'Commission (optional)';

  @override
  String get investmentWithheld => 'Tax withheld (optional)';

  @override
  String get instrumentCreate => 'New instrument';

  @override
  String get instrumentClass => 'Class';

  @override
  String get instrumentName => 'Name';

  @override
  String get instrumentScale => 'Decimals (0–18)';

  @override
  String get instrumentScaleInvalid => 'A whole number from 0 to 18';

  @override
  String get instrumentIdentifier => 'Identifier';

  @override
  String get instrumentByIsin => 'ISIN';

  @override
  String get instrumentByTicker => 'Ticker and exchange';

  @override
  String get instrumentByToken => 'Token on a network';

  @override
  String get instrumentTicker => 'Ticker';

  @override
  String get instrumentExchange => 'Exchange (optional)';

  @override
  String get instrumentNetwork => 'Network, e.g. ethereum';

  @override
  String get instrumentContract => 'Contract (empty for the native coin)';

  @override
  String get instrumentFieldRequired => 'Required';

  @override
  String get instrumentDuplicate => 'This instrument already exists';

  @override
  String get priceCreateTitle => 'Instrument price';

  @override
  String get priceAmount => 'Price of one unit';

  @override
  String overviewHoldingsPart(String amount) {
    return 'Of which investments: $amount';
  }

  @override
  String overviewUnpriced(int count) {
    return 'Instruments without a price, left out: $count';
  }

  @override
  String get overviewStructure => 'Structure of assets';

  @override
  String overviewStructureLabel(String name, String amount, int percent) {
    return '$name: $amount, $percent percent';
  }

  @override
  String overviewShare(int percent) {
    return '$percent %';
  }

  @override
  String get connectHintIbkr =>
      'Fynona reads Interactive Brokers statements through the Flex Web Service: read-only, no access to trading. Set it up in Client Portal:';

  @override
  String get ibkrStepToken =>
      'Performance & Reports → Flex Queries → Flex Web Service Configuration: turn the service on and create a token. Its lifetime is 6 hours to 1 year; once it expires, the connection asks for a new one. Leave the IP restriction empty: the Fynona server uses the token, not your device. A new token cancels the previous one.';

  @override
  String get ibkrStepQuery =>
      'Flex Queries → Activity Flex Query → «+»: turn on the sections Account Information, Cash Report, Cash Transactions, Corporate Actions, Open Positions, Financial Instrument Information and Trades, each with all its fields. Choose Trades: Execution; Cash Transactions and Corporate Actions: Detail; Open Positions: Summary.';

  @override
  String get ibkrStepFormat =>
      'Delivery Configuration: format XML, period Last 365 Calendar Days, date format yyyyMMdd or yyyy-MM-dd. Save the query.';

  @override
  String get ibkrStepPaste =>
      'Copy the Query ID from the list of queries and paste it with the token below. They are stored only encrypted on the server.';

  @override
  String get ibkrToken => 'Flex token';

  @override
  String get ibkrQueryId => 'Query ID';

  @override
  String get ibkrErrorToken =>
      'IBKR refused the token or the Query ID: the token is invalid or has expired. Create a new token in Flex Web Service Configuration and check the Query ID.';

  @override
  String ibkrErrorRateLimit(int minutes) {
    return 'IBKR limits the requests of this token (up to 10 a minute). Try again in $minutes min.';
  }

  @override
  String get ibkrErrorUnavailable =>
      'IBKR did not answer or refused the request. Most often the token is restricted to an IP address: create a new token without an IP restriction. Also check that the Query ID belongs to an Activity Flex Query of this account. Otherwise, try again later.';

  @override
  String get connectHintWallet =>
      'Paste the public address of the wallet: it only lets Fynona read the balance. Fynona reads the network\'s coin and popular tokens (USDT and USDC on Ethereum, USDT on Tron). Lists show the address shortened.';

  @override
  String get walletNetwork => 'Network';

  @override
  String get networkBitcoin => 'Bitcoin';

  @override
  String get networkEthereum => 'Ethereum';

  @override
  String get networkTron => 'Tron';

  @override
  String walletAddressInvalid(String network) {
    return 'This is not a $network address. Check that it was copied in full.';
  }

  @override
  String get investmentsConnect => 'Connect IBKR or a wallet';

  @override
  String get investmentsConnectHint =>
      'To connect IBKR or a wallet, choose an investment profile or create one.';

  @override
  String get reconTitle => 'Reconciliation with the source';

  @override
  String reconRow(String book, String reported) {
    return 'Book: $book · Source: $reported';
  }

  @override
  String reconReportedAt(String date) {
    return 'Source data as of $date';
  }

  @override
  String reconDifference(String difference) {
    return 'Difference: $difference';
  }

  @override
  String get reconMatch => 'Matches';

  @override
  String get reconMismatchHint =>
      'The book quantity differs from the source\'s: some operations are missing or loaded twice. Sync the connection; for IBKR check that the Flex Query covers every trade, for a wallet that manual operations do not repeat synced ones.';

  @override
  String get reconNoReport =>
      'The source has not reported a quantity yet: sync the connection.';

  @override
  String get discoveredTitle => 'Found';

  @override
  String get discoveredHint =>
      'Tokens a sync found on the wallet. Track a token to count it in the capital, or ignore it.';

  @override
  String get discoveredEmpty => 'No new tokens found.';

  @override
  String discoveredBalance(String quantity) {
    return 'Balance: $quantity';
  }

  @override
  String get discoveredTrack => 'Track';

  @override
  String get discoveredIgnore => 'Ignore';

  @override
  String get discoveredRestore => 'Restore';

  @override
  String discoveredTrackLabel(String symbol) {
    return 'Track $symbol';
  }

  @override
  String discoveredIgnoreLabel(String symbol) {
    return 'Ignore $symbol';
  }

  @override
  String discoveredRestoreLabel(String symbol) {
    return 'Restore $symbol';
  }

  @override
  String discoveredIgnored(int count) {
    return 'Ignored: $count';
  }

  @override
  String discoveredWaiting(int count) {
    return 'Found tokens waiting for a decision: $count';
  }

  @override
  String get investmentsEstimated => 'estimated';

  @override
  String get investmentsEstimatedHint =>
      'Estimated cost: the wallet balance increase valued at the snapshot\'s price, not a price paid.';

  @override
  String get portfolioTitle => 'Portfolio';

  @override
  String portfolioOf(String name) {
    return 'Portfolio “$name”';
  }

  @override
  String get portfolioSubtitle => 'Target allocation and rebalancing';

  @override
  String get portfolioAllocation => 'Allocation: current and target';

  @override
  String portfolioTotal(String amount, String date) {
    return 'Instruments valued: $amount on $date';
  }

  @override
  String get portfolioAllocationEmpty => 'No priced instruments yet.';

  @override
  String portfolioCash(String amount) {
    return 'Money outside the allocation: $amount';
  }

  @override
  String get portfolioUnpriced => 'Left out';

  @override
  String portfolioUnpricedRow(String name, String quantity, String reason) {
    return '$name: $quantity — $reason';
  }

  @override
  String get portfolioNoPrice => 'no price';

  @override
  String get portfolioNoRate => 'no rate for the price currency';

  @override
  String portfolioRowLabel(
    String name,
    String value,
    String current,
    String target,
  ) {
    return '$name: $value, now $current percent, target $target percent';
  }

  @override
  String portfolioRowLabelNoTarget(String name, String value, String current) {
    return '$name: $value, now $current percent, no target';
  }

  @override
  String portfolioCurrent(String percent) {
    return 'Now: $percent %';
  }

  @override
  String portfolioTarget(String percent) {
    return 'Target: $percent %';
  }

  @override
  String get portfolioNoTarget => 'No target';

  @override
  String get portfolioTargets => 'Target allocation';

  @override
  String get portfolioTargetsEmpty => 'No targets yet.';

  @override
  String portfolioPercent(String percent) {
    return '$percent %';
  }

  @override
  String get portfolioEditTargets => 'Edit targets';

  @override
  String get portfolioBasis => 'Targets by';

  @override
  String get portfolioBasisClass => 'instrument class';

  @override
  String get portfolioBasisInstrument => 'instrument';

  @override
  String get portfolioNoInstruments =>
      'The portfolio holds no instruments yet.';

  @override
  String get portfolioWeightInvalid =>
      'A percent above 0 and up to 100, at most 4 decimals';

  @override
  String portfolioSum(String sum) {
    return 'Total: $sum %';
  }

  @override
  String get portfolioSumNeeded => 'must be exactly 100 %';

  @override
  String get calculatorTitle => 'Rebalancing calculator';

  @override
  String get calculatorNote =>
      'This is only a calculation: nothing is bought or sold, and taxes are ignored.';

  @override
  String get calculatorNeedsTargets => 'Set the targets first.';

  @override
  String get calculatorMode => 'Mode';

  @override
  String get calculatorRebalance => 'Rebalance';

  @override
  String get calculatorDeposit => 'Deposit';

  @override
  String get calculatorWithdraw => 'Withdraw';

  @override
  String get calculatorAmount => 'Amount';

  @override
  String get calculatorRun => 'Calculate';

  @override
  String get calculatorUpgrade =>
      'The calculator is not on your plan. Targets can be set on any plan.';

  @override
  String calculatorTrades(String mode) {
    return 'Suggested trades: $mode';
  }

  @override
  String get calculatorBalanced => 'The portfolio already matches the targets.';

  @override
  String calculatorBuy(String quantity, String name, String amount) {
    return 'Buy $quantity $name for $amount';
  }

  @override
  String calculatorSell(String quantity, String name, String amount) {
    return 'Sell $quantity $name for $amount';
  }

  @override
  String calculatorPrice(String price) {
    return 'Price: $price';
  }

  @override
  String calculatorTotals(String before, String after) {
    return 'Value: $before → $after';
  }

  @override
  String calculatorCashLeft(String amount) {
    return 'Money left: $amount';
  }

  @override
  String calculatorUnreachable(String name) {
    return 'Target “$name” is unreachable: no priced instrument';
  }

  @override
  String get portfolioPercentSign => '%';

  @override
  String moneyAccountProvisional(String amount) {
    return 'Provisional trades: $amount — the next daily statement confirms them; they are not in the difference to the bank';
  }

  @override
  String reconProvisional(String quantity) {
    return 'Of which provisional: $quantity — today\'s trades the source has not reported yet, so they are left out of the reconciliation';
  }

  @override
  String investmentsProvisionalQuantity(String quantity) {
    return 'Provisional: $quantity — today\'s trades, confirmed by the next daily statement';
  }

  @override
  String get investmentsProvisional => 'provisional';

  @override
  String get investmentsProvisionalHint =>
      'Provisional trade: IBKR confirmed the execution, but the daily statement does not have it yet. The next statement confirms it, corrects its figures or reverses it.';

  @override
  String get ibkrStepConfirms =>
      'Optional, for same-day trades: Flex Queries → Trade Confirmation Flex Query → «+»: turn on the section Trade Confirmations with the fields Account ID, Trade ID, Execution ID, Symbol, Asset Category, Currency, Buy/Sell, Quantity, Price, Commission, Date/Time and Trade Date (or all fields); format XML, period Today. Save the query and paste its Query ID into «Trade confirmations Query ID». Trades then appear within minutes as provisional, and the daily statement confirms them.';

  @override
  String get ibkrConfirmQueryId => 'Trade confirmations Query ID';

  @override
  String get ibkrConfirmQueryIdOptional =>
      'Trade confirmations Query ID (optional)';

  @override
  String get ibkrConfirmQueryIdKeep =>
      'An empty field keeps the stored confirmations Query ID.';

  @override
  String get ibkrConfirmQueryIdDigits => 'A Query ID has digits only.';

  @override
  String get ibkrConfirmsHint =>
      'Add a Trade Confirmation Flex Query so today\'s trades appear at once as provisional. IBKR checks the queries with the token, so enter the token and the statement\'s Query ID again:';

  @override
  String get connectionAddConfirms => 'Add for same-day trades';

  @override
  String get analyticsPrevMonth => 'Previous month';

  @override
  String get analyticsNextMonth => 'Next month';

  @override
  String analyticsPeriodLabel(String period) {
    return 'Period: $period. Choose another';
  }

  @override
  String get analyticsCurrency => 'Display currency';

  @override
  String get analyticsCurrencyDefault => 'My currency';

  @override
  String get analyticsProfileReport => 'Profile report';

  @override
  String get analyticsCashFlow => 'Cash flow';

  @override
  String get analyticsCategories => 'Categories';

  @override
  String get analyticsCapitalTrend => 'Capital trend';

  @override
  String get analyticsFopTurnover => 'FOP turnover';

  @override
  String get analyticsEmpty => 'No operations in this period';

  @override
  String get analyticsCapitalEmpty => 'No capital data for this period';

  @override
  String analyticsFlowSummary(String inflow, String outflow, String net) {
    return 'In $inflow · out $outflow · net $net';
  }

  @override
  String analyticsBucketLabel(
    String period,
    String inflow,
    String outflow,
    String net,
  ) {
    return '$period: in $inflow, out $outflow, net $net';
  }

  @override
  String analyticsInterProfile(String inflow, String outflow) {
    return 'Between profiles: received $inflow, sent $outflow';
  }

  @override
  String analyticsPointLabel(String date, String total) {
    return '$date: capital $total';
  }

  @override
  String analyticsCapitalLast(String total) {
    return 'At the end of the period: $total';
  }

  @override
  String get analyticsExpense => 'Expenses';

  @override
  String get analyticsIncome => 'Income';

  @override
  String analyticsCategoryLabel(String name, String value) {
    return '$name: $value';
  }

  @override
  String analyticsPercent(String percent) {
    return '$percent %';
  }

  @override
  String analyticsFopDetail(String revenue, String limit) {
    return '$revenue of $limit';
  }

  @override
  String get analyticsFopOk => 'Within the limit';

  @override
  String get analyticsFopWarning => 'Over 80 % of the limit';

  @override
  String get analyticsFopExceeded => 'Limit exceeded';

  @override
  String analyticsFopLabel(
    String name,
    String regime,
    String revenue,
    String limit,
    String percent,
    String state,
  ) {
    return '$name, $regime: revenue $revenue of the limit $limit, $percent %. $state';
  }

  @override
  String analyticsFopNotFop(String name) {
    return '$name: not a FOP profile';
  }

  @override
  String analyticsFopNoRegime(String name) {
    return '$name: no tax group on this date';
  }

  @override
  String analyticsFopNoLimit(String name) {
    return '$name: this group has no revenue limit';
  }

  @override
  String analyticsFopNoLimitVersion(String name) {
    return '$name: the limit for this year is not known yet';
  }

  @override
  String analyticsPartialRates(String list) {
    return 'Incomplete: no rates for $list';
  }

  @override
  String analyticsPartialPrices(String list) {
    return 'Incomplete: no prices for $list';
  }

  @override
  String analyticsListMore(String list, String count) {
    return '$list and $count more';
  }

  @override
  String operationsTotalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations',
      one: '$count operation',
    );
    return '$_temp0';
  }

  @override
  String operationsTotalsLine(
    String currency,
    String inflow,
    String outflow,
    String net,
  ) {
    return '$currency: in $inflow, out $outflow, net $net';
  }

  @override
  String operationsTotalsDisplay(String inflow, String outflow, String net) {
    return 'Total: in $inflow, out $outflow, net $net';
  }

  @override
  String moneyAccountReportedMore(String reported, String difference) {
    return 'Bank: $reported · the bank shows $difference more';
  }

  @override
  String moneyAccountReportedLess(String reported, String difference) {
    return 'Bank: $reported · the bank shows $difference less';
  }

  @override
  String moneyAccountReportedMatch(String reported) {
    return 'Bank: $reported · matches the books';
  }

  @override
  String analyticsFopTitle(String name, String regime) {
    return '$name · $regime';
  }

  @override
  String get dashboardWidgets => 'Widgets';

  @override
  String get dashboardEdit => 'Edit widgets';

  @override
  String get dashboardDone => 'Done';

  @override
  String get dashboardAdd => 'Add a widget';

  @override
  String dashboardRemove(String name) {
    return 'Remove: $name';
  }

  @override
  String dashboardMoveUp(String name) {
    return 'Move up: $name';
  }

  @override
  String dashboardMoveDown(String name) {
    return 'Move down: $name';
  }

  @override
  String get dashboardConflict =>
      'The widgets were changed elsewhere. The new version is shown — make your change again.';

  @override
  String get dashboardEmpty => 'No widgets. Add them in the widget settings.';

  @override
  String get dashboardPortfolio => 'Portfolio structure';

  @override
  String get dashboardUnreconciled => 'Unreconciled';

  @override
  String get dashboardConnections => 'Connections';

  @override
  String get dashboardPeriodMonth => 'this month';

  @override
  String get dashboardPeriodQuarter => '3 months';

  @override
  String get dashboardPeriodYear => '12 months';

  @override
  String dashboardTitlePeriod(String title, String period) {
    return '$title · $period';
  }

  @override
  String dashboardUnreconciledCount(String count) {
    return 'Waiting for reconciliation: $count';
  }

  @override
  String get dashboardUnreconciledNone => 'Everything is reconciled';

  @override
  String get dashboardOpen => 'Open';

  @override
  String dashboardConnectionsSummary(String active, String attention) {
    return 'Working: $active · Need attention: $attention';
  }

  @override
  String get dashboardConnectionsNone => 'No connections';

  @override
  String dashboardWidgetLabel(String title, String summary) {
    return 'Widget $title: $summary';
  }

  @override
  String dashboardCategoriesSummary(String name, String amount) {
    return 'Largest expense: $name, $amount';
  }

  @override
  String dashboardRecentSummary(String count) {
    return 'Operations: $count';
  }

  @override
  String get notificationsKinds => 'What to send';

  @override
  String get notificationsConnectionAttention => 'A connection needs attention';

  @override
  String get notificationsFopLimit => 'FOP income limit';

  @override
  String get notificationsLargeInflow => 'Large inflow';

  @override
  String get notificationsExportReady => 'Export ready';

  @override
  String get notificationsThreshold => 'Large inflow threshold';

  @override
  String get notificationsThresholdAmount => 'Amount';

  @override
  String get notificationsThresholdCurrency => 'Currency';

  @override
  String get notificationsThresholdHint => 'Empty means no threshold';

  @override
  String get notificationsThresholdInvalid =>
      'A positive number with at most two decimals, e.g. 5000.50';

  @override
  String notificationsThresholdCurrent(String amount) {
    return 'Current threshold: $amount';
  }

  @override
  String get notificationsConflict =>
      'The settings changed elsewhere. They are reloaded — make your changes again.';

  @override
  String get notificationsPushOff =>
      'Push notifications are not allowed on this device. Events still show up in the app.';

  @override
  String get notificationsPushAllow => 'Allow notifications';

  @override
  String get notificationsPushUnavailable =>
      'This device has no push notifications. Events show up in the app.';

  @override
  String get inboxEmpty => 'No notifications yet';

  @override
  String get inboxReadAll => 'Mark all read';

  @override
  String inboxUnreadItem(String title) {
    return 'Unread: $title';
  }

  @override
  String inboxUnreadLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '$count unread',
    );
    return '$name, $_temp0';
  }

  @override
  String inboxBannerLabel(String title, String body) {
    return 'New notification: $title\n$body';
  }
}
