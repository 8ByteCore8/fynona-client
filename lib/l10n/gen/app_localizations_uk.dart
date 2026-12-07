// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Fynona';

  @override
  String get navOverview => 'Огляд';

  @override
  String get navOperations => 'Операції';

  @override
  String get navAnalytics => 'Аналітика';

  @override
  String get navMore => 'Ще';

  @override
  String get navLandmark => 'Основна навігація';

  @override
  String get profileAll => 'Усі профілі';

  @override
  String profileSwitcherLabel(String name) {
    return 'Профіль: $name. Змінити профіль';
  }

  @override
  String get profileSheetTitle => 'Профіль';

  @override
  String get moreProfiles => 'Профілі';

  @override
  String get moreConnections => 'Підключення та рахунки';

  @override
  String get moreCategories => 'Категорії та правила';

  @override
  String get moreReconciliation => 'Звірка';

  @override
  String get moreInvestments => 'Інвестиції';

  @override
  String get moreExports => 'Вивантаження';

  @override
  String get exportsEmpty => 'Вивантажень ще немає.';

  @override
  String exportRowTitle(String format, String created) {
    return '$format · $created';
  }

  @override
  String get exportsNew => 'Нове вивантаження';

  @override
  String get exportAction => 'Вивантажити';

  @override
  String get exportFormat => 'Формат';

  @override
  String get exportProfile => 'Профіль';

  @override
  String get exportProfileAll => 'Усі профілі';

  @override
  String exportFormatLocked(String format) {
    return '$format: немає у вашому тарифі';
  }

  @override
  String get exportStatusQueued => 'У черзі';

  @override
  String get exportStatusRunning => 'Готуємо файл…';

  @override
  String exportStatusReady(int rows) {
    return 'Готово, рядків: $rows';
  }

  @override
  String get exportTooLarge =>
      'Забагато операцій: понад 50 000. Звузьте період або фільтри.';

  @override
  String get exportFailed => 'Не вдалося підготувати файл. Спробуйте ще раз.';

  @override
  String get exportGone =>
      'Файл більше не зберігається. Почніть нове вивантаження.';

  @override
  String get exportStarted => 'Вивантаження почато: файл з\'явиться в списку.';

  @override
  String get moreSubscription => 'Підписка';

  @override
  String get moreSecurity => 'Безпека';

  @override
  String get moreNotifications => 'Сповіщення';

  @override
  String get moreNotificationSettings => 'Налаштування сповіщень';

  @override
  String get moreAbout => 'Про застосунок';

  @override
  String get moreAppearance => 'Вигляд';

  @override
  String get settingsNoGlass => 'Без скла';

  @override
  String get settingsNoGlassHint => 'Непрозорі панелі замість розмиття';

  @override
  String get settingsHighContrast => 'Високий контраст';

  @override
  String get comingSoon => 'Незабаром';

  @override
  String get connectionLost => 'Немає звʼязку з сервером';

  @override
  String get appOutdatedTitle => 'Застосунок застарів';

  @override
  String get appOutdatedMessage => 'Оновіть застосунок, щоб продовжити роботу.';

  @override
  String get appOutdatedReload => 'Перезавантажити';

  @override
  String get serverBehindTitle => 'Сервіс оновлюється';

  @override
  String get serverBehindMessage => 'Спробуйте пізніше.';

  @override
  String get serverBehindRetry => 'Спробувати ще раз';

  @override
  String get authEmail => 'Електронна пошта';

  @override
  String get authPassword => 'Пароль';

  @override
  String get authNewPassword => 'Новий пароль (щонайменше 8 символів)';

  @override
  String get authSignInTitle => 'Вхід';

  @override
  String get authSignInAction => 'Увійти';

  @override
  String get authSignUpTitle => 'Реєстрація';

  @override
  String get authSignUpAction => 'Зареєструватися';

  @override
  String get authToSignUp => 'Немає акаунта? Зареєструватися';

  @override
  String get authToSignIn => 'Уже маєте акаунт? Увійти';

  @override
  String get authBackToSignIn => 'До входу';

  @override
  String get authForgotPassword => 'Забули пароль?';

  @override
  String get authPasskeySignIn => 'Увійти з ключем доступу';

  @override
  String get authAppleSignIn => 'Увійти через Apple';

  @override
  String get authGoogleSignIn => 'Увійти через Google';

  @override
  String get authSoon => 'Скоро';

  @override
  String get authPasskeyFailed => 'Не вдалося увійти з ключем доступу';

  @override
  String get authInvalidCredentials => 'Неправильна пошта або пароль';

  @override
  String get authEmailUnverified =>
      'Спершу підтвердіть пошту за посиланням з листа';

  @override
  String get authAccountBlocked =>
      'Акаунт заблоковано. Зверніться до підтримки';

  @override
  String get authRateLimited => 'Забагато спроб. Спробуйте пізніше';

  @override
  String get authNetworkError => 'Немає звʼязку з сервером. Спробуйте ще раз';

  @override
  String get authUnknownError => 'Щось пішло не так. Спробуйте ще раз';

  @override
  String get authEmailInvalid => 'Введіть адресу пошти';

  @override
  String get authPasswordRequired => 'Введіть пароль';

  @override
  String get authPasswordTooShort => 'Щонайменше 8 символів';

  @override
  String get authVerifyPendingTitle => 'Перевірте пошту';

  @override
  String authVerifyPendingMessage(String email) {
    return 'Ми надіслали лист на $email: у ньому наступний крок реєстрації.';
  }

  @override
  String get authVerifyPendingInvite =>
      'Якщо реєстрація тут лише за запрошеннями, лист пояснить, що робити далі.';

  @override
  String get authVerifyPendingHint =>
      'Листа немає? Перевірте вхідні та теку «Спам» або надішліть лист ще раз.';

  @override
  String get authResendAction => 'Надіслати лист ще раз';

  @override
  String authResendCountdown(int seconds) {
    return 'Надіслати ще раз можна через $seconds с';
  }

  @override
  String get authResendSent =>
      'Якщо цю адресу ще треба підтвердити, ми надіслали на неї новий лист. Попередні посилання більше не діють.';

  @override
  String get authSignUpAgain => 'Зареєструватися ще раз';

  @override
  String get authVerifyTitle => 'Підтвердження пошти';

  @override
  String get authVerifyDone => 'Пошту підтверджено. Тепер можна увійти';

  @override
  String get authLinkInvalid => 'Посилання недійсне або застаріло';

  @override
  String get authForgotTitle => 'Відновлення пароля';

  @override
  String get authForgotSend => 'Надіслати посилання';

  @override
  String get authForgotSent =>
      'Якщо акаунт з цією поштою існує, ми надіслали на неї посилання для нового пароля.';

  @override
  String get authResetTitle => 'Новий пароль';

  @override
  String get authResetAction => 'Зберегти пароль';

  @override
  String get authResetDone => 'Пароль змінено. Увійдіть з новим паролем';

  @override
  String get authMfaTitle => 'Підтвердження входу';

  @override
  String get authMfaCode => 'Код із застосунку автентифікації';

  @override
  String get authMfaRecoveryCode => 'Резервний код';

  @override
  String get authMfaUseRecovery => 'Використати резервний код';

  @override
  String get authMfaUseCode => 'Використати код із застосунку';

  @override
  String get authMfaCodeInvalid => 'Введіть 6 цифр';

  @override
  String get authMfaInvalid => 'Неправильний код';

  @override
  String get authMfaExpired => 'Час вийшов. Увійдіть ще раз';

  @override
  String get authMfaAction => 'Підтвердити';

  @override
  String get authLoading => 'Відновлення сесії';

  @override
  String get authSignOut => 'Вийти';

  @override
  String get moreAccount => 'Акаунт';

  @override
  String get commonCancel => 'Скасувати';

  @override
  String get commonClose => 'Закрити';

  @override
  String get commonConfirm => 'Підтвердити';

  @override
  String get commonCopied => 'Скопійовано';

  @override
  String get commonCopy => 'Копіювати';

  @override
  String get commonDelete => 'Видалити';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonRetry => 'Повторити';

  @override
  String get commonSave => 'Зберегти';

  @override
  String commonSavedTo(String where) {
    return 'Збережено: $where';
  }

  @override
  String get commonSaveFailed => 'Не вдалося зберегти файл';

  @override
  String get securitySessions => 'Сесії';

  @override
  String get securitySessionThisDevice => 'Цей пристрій';

  @override
  String get securitySessionUnknownDevice => 'Невідомий пристрій';

  @override
  String securitySessionLastUsed(String date) {
    return 'востаннє $date';
  }

  @override
  String get securitySessionRevoke => 'Завершити сесію';

  @override
  String get securitySessionsRevokeOthers => 'Вийти на інших пристроях';

  @override
  String get securitySessionsRevokeOthersConfirm =>
      'Завершити всі сесії, крім цієї? На інших пристроях доведеться увійти знову.';

  @override
  String get securityTotp => 'Двофакторна автентифікація';

  @override
  String get securityTotpOff => 'Вимкнено';

  @override
  String get securityTotpOffHint =>
      'Код із застосунку-автентифікатора під час входу';

  @override
  String get securityTotpOn => 'Увімкнено';

  @override
  String securityRecoveryCodesLeft(int count) {
    return 'Резервних кодів залишилось: $count';
  }

  @override
  String get securityTotpEnable => 'Увімкнути';

  @override
  String get securityTotpDisable => 'Вимкнути 2FA';

  @override
  String get securityTotpDisableConfirm =>
      'Вхід знову буде лише за паролем. Підтвердіть кодом із застосунку або паролем.';

  @override
  String get securityTotpOrPassword => 'Або пароль';

  @override
  String get securityTotpRegenerate => 'Нові резервні коди';

  @override
  String get securityTotpRegenerateHint =>
      'Старі коди перестануть діяти. Введіть код із застосунку.';

  @override
  String get securityTotpCode => 'Код із застосунку';

  @override
  String get securityTotpCodeInvalid => 'Шість цифр';

  @override
  String get securityPasskeys => 'Ключі доступу';

  @override
  String get securityPasskeysEmpty => 'Ключів доступу ще немає';

  @override
  String get securityPasskeyAdd => 'Додати ключ доступу';

  @override
  String get securityPasskeyName => 'Назва, наприклад MacBook';

  @override
  String securityPasskeyCreated(String date) {
    return 'Додано $date';
  }

  @override
  String securityPasskeyDeleteConfirm(String name) {
    return 'Видалити ключ доступу «$name»? Увійти з ним більше не вийде.';
  }

  @override
  String get totpSetupTitle => 'Увімкнення 2FA';

  @override
  String get totpSetupScan =>
      'Відскануйте QR-код застосунком-автентифікатором або введіть ключ вручну, потім введіть код, який він покаже.';

  @override
  String get totpSetupQrLabel => 'QR-код для застосунку-автентифікатора';

  @override
  String get totpSetupManualKey => 'Ключ для введення вручну';

  @override
  String get recoveryCodesTitle => 'Резервні коди';

  @override
  String get recoveryCodesHint =>
      'Збережіть ці коди в надійному місці: кожен один раз відкриває вхід без телефона. Більше їх не буде показано.';

  @override
  String get accountProfile => 'Профіль';

  @override
  String get accountDisplayName => 'Ім\'я';

  @override
  String get accountLocale => 'Мова';

  @override
  String get accountCurrency => 'Валюта підсумків';

  @override
  String get accountCurrencyInvalid =>
      'Код валюти з трьох латинських літер, наприклад UAH';

  @override
  String get accountSaved => 'Збережено';

  @override
  String get accountConflict =>
      'Акаунт змінено в іншому місці. Дані оновлено — внесіть зміни ще раз.';

  @override
  String get accountEmail => 'Пошта';

  @override
  String accountEmailPending(String email) {
    return 'Очікує підтвердження: $email. Відкрийте посилання з листа.';
  }

  @override
  String get accountEmailChange => 'Змінити пошту';

  @override
  String get accountEmailNew => 'Нова пошта';

  @override
  String get accountReauthHint =>
      'Підтвердіть, що це ви: пароль і, якщо 2FA увімкнено, код або резервний код.';

  @override
  String get accountReauthCode => 'Код 2FA або резервний код';

  @override
  String get accountExport => 'Експорт даних';

  @override
  String get accountExportHint => 'Архів усіх ваших даних у форматі JSON.';

  @override
  String get accountExportStart => 'Почати експорт';

  @override
  String get accountExportPending => 'Готуємо архів…';

  @override
  String get accountExportReady => 'Архів готовий';

  @override
  String accountExportReadyUntil(String date) {
    return 'Архів готовий, доступний до $date';
  }

  @override
  String get accountExportDownload => 'Завантажити';

  @override
  String get accountExportFailed => 'Експорт не вдався. Спробуйте ще раз.';

  @override
  String get accountExportExpired =>
      'Архів більше недоступний. Почніть новий експорт.';

  @override
  String get accountDanger => 'Видалення акаунта';

  @override
  String get accountDelete => 'Видалити акаунт';

  @override
  String get accountDeleteWarning =>
      'Акаунт і всі дані буде видалено назавжди. Цю дію не можна скасувати.';

  @override
  String accountDeleteType(String email) {
    return 'Щоб підтвердити, введіть $email';
  }

  @override
  String get languageUk => 'Українська';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String subscriptionPlan(String name) {
    return 'Тариф: $name';
  }

  @override
  String get subscriptionEntitlements => 'Що входить';

  @override
  String get entitlementProfilesMax => 'Профілі';

  @override
  String get entitlementConnectionsMax => 'Підключення';

  @override
  String get entitlementConnectorsBusiness => 'Бізнес-підключення';

  @override
  String get entitlementHistoryMonths => 'Історія, місяців';

  @override
  String get entitlementSyncMinInterval => 'Синхронізація не частіше ніж';

  @override
  String get entitlementExports => 'Формати вивантаження';

  @override
  String get entitlementAiAnalyses => 'AI-аналізи на місяць';

  @override
  String get entitlementInvestmentsRebalance => 'Ребалансування портфеля';

  @override
  String get entitlementUnlimited => 'Без обмежень';

  @override
  String get entitlementYes => 'Так';

  @override
  String get entitlementNo => 'Ні';

  @override
  String entitlementMinutes(int count) {
    return '$count хв';
  }

  @override
  String get planOfferTitle => 'Ліміт тарифу вичерпано';

  @override
  String planOfferMessage(String entitlement) {
    return '«$entitlement» на вашому тарифі вичерпано. Більше дають тарифи нижче.';
  }

  @override
  String get planOfferMessageUnknown => 'Ця дія не входить у ваш тариф.';

  @override
  String get planOfferSeePlans => 'Мій тариф';

  @override
  String get commonCreate => 'Створити';

  @override
  String get commonRename => 'Перейменувати';

  @override
  String get commonArchive => 'В архів';

  @override
  String get commonUnarchive => 'Повернути з архіву';

  @override
  String get commonArchived => 'В архіві';

  @override
  String get commonName => 'Назва';

  @override
  String get commonNameRequired => 'Вкажіть назву';

  @override
  String commonActions(String name) {
    return 'Дії: $name';
  }

  @override
  String get commonConflict =>
      'Дані змінено в іншому місці. Показано нову версію — повторіть дію.';

  @override
  String get commonPlanLimit => 'Ліміт вашого тарифу вичерпано';

  @override
  String get profilesEmpty => 'Профілів ще немає';

  @override
  String get profilesSelectHint => 'Оберіть профіль зі списку';

  @override
  String get profileCreate => 'Новий профіль';

  @override
  String get profileTemplate => 'Шаблон';

  @override
  String get templatePersonal => 'Особистий';

  @override
  String get templateFop => 'ФОП';

  @override
  String get templateTov => 'ТОВ';

  @override
  String get templateInvestment => 'Інвестиції';

  @override
  String profileSummary(String template, String currency) {
    return '$template · $currency';
  }

  @override
  String profileDeleteConfirm(String name) {
    return 'Видалити профіль «$name» з усіма рахунками, операціями й режимами? Цю дію не можна скасувати.';
  }

  @override
  String get regimesTitle => 'Податковий режим';

  @override
  String get regimesEmpty => 'Режим ще не задано';

  @override
  String get regimeChange => 'Змінити режим з дати';

  @override
  String get regimeField => 'Режим';

  @override
  String get regimeVatPayer => 'Платник ПДВ';

  @override
  String get regimeFrom => 'Діє з (РРРР-ММ-ДД)';

  @override
  String get regimePickDate => 'Обрати дату';

  @override
  String get regimeDateInvalid => 'Дата у форматі РРРР-ММ-ДД';

  @override
  String regimeInterval(String from, String to) {
    return '$from — $to';
  }

  @override
  String regimeOpen(String from) {
    return 'з $from';
  }

  @override
  String get regimeVatYes => 'платник ПДВ';

  @override
  String get regimeVatNo => 'без ПДВ';

  @override
  String get regimeFopG1 => 'ФОП, 1 група';

  @override
  String get regimeFopG2 => 'ФОП, 2 група';

  @override
  String get regimeFopG3 => 'ФОП, 3 група';

  @override
  String get regimeFopG4 => 'ФОП, 4 група';

  @override
  String get regimeFopGeneral => 'ФОП, загальна система';

  @override
  String get regimeTovG3 => 'ТОВ, 3 група';

  @override
  String get regimeTovGeneral => 'ТОВ, загальна система';

  @override
  String get accountsTitle => 'Рахунки';

  @override
  String get accountsEmpty => 'Рахунків ще немає';

  @override
  String get moneyAccountCreate => 'Новий рахунок';

  @override
  String get moneyAccountKind => 'Тип';

  @override
  String get kindBank => 'Банківський рахунок';

  @override
  String get kindCard => 'Картка';

  @override
  String get kindCash => 'Готівка';

  @override
  String get kindBrokerCash => 'Брокерський рахунок';

  @override
  String get kindWallet => 'Гаманець';

  @override
  String get moneyAccountCurrency => 'Валюта';

  @override
  String get moneyAccountCurrencyInvalid =>
      'Код валюти: 2–16 великих латинських літер або цифр';

  @override
  String get moneyAccountOpening => 'Початковий залишок (необов’язково)';

  @override
  String get moneyAccountOpeningInvalid => 'Число, наприклад 1250.50';

  @override
  String moneyAccountDeleteConfirm(String name) {
    return 'Видалити рахунок «$name» з усіма його операціями? Цю дію не можна скасувати.';
  }

  @override
  String moneyAccountBalanceLabel(String balance) {
    return 'Залишок: $balance';
  }

  @override
  String get moneyAccountMoreCurrencies => 'Інші валюти рахунку';

  @override
  String get moneyAccountCurrencies => 'Валюти';

  @override
  String moneyAccountPrimaryCurrency(String currency) {
    return 'Основна валюта $currency лишається завжди';
  }

  @override
  String get moneyAccountCommodityInUse =>
      'Цю валюту не можна прибрати: на рахунку є операції в ній.';

  @override
  String get moneyAccountExchange => 'Обмін валют';

  @override
  String get exchangeFromCurrency => 'Віддаю';

  @override
  String get exchangeFromAmount => 'Сума списання';

  @override
  String get exchangeToCurrency => 'Отримую';

  @override
  String get exchangeToAmount => 'Сума зарахування';

  @override
  String get exchangeSameCurrency => 'Оберіть дві різні валюти';

  @override
  String get operationsFilterNone => 'Усі операції · Фільтри';

  @override
  String operationsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фільтра',
      many: '$count фільтрів',
      few: '$count фільтри',
      one: '$count фільтр',
    );
    return '$_temp0';
  }

  @override
  String get operationsFilters => 'Фільтри';

  @override
  String get operationsFilterAny => 'Усі';

  @override
  String get operationsFilterDates => 'Дати';

  @override
  String operationsFilterInterval(String from, String to) {
    return '$from — $to';
  }

  @override
  String get operationsFilterClearDates => 'Прибрати дати';

  @override
  String get operationsFilterReset => 'Скинути';

  @override
  String get operationsFilterApply => 'Застосувати';

  @override
  String get operationsSelectHint => 'Виберіть операцію';

  @override
  String get operationsEmpty => 'Операцій немає';

  @override
  String get operationCreate => 'Нова операція';

  @override
  String get operationEdit => 'Редагувати';

  @override
  String get operationTitle => 'Операція';

  @override
  String get operationPending => 'Очікує';

  @override
  String get operationNoValue => '—';

  @override
  String operationAmountLabel(String amount) {
    return 'Сума: $amount';
  }

  @override
  String get operationAccount => 'Рахунок';

  @override
  String get operationAccountRequired => 'Виберіть рахунок';

  @override
  String get operationCategory => 'Категорія';

  @override
  String get operationCategoryAuto => 'За правилами';

  @override
  String get operationCounterparty => 'Контрагент';

  @override
  String get operationDescription => 'Опис';

  @override
  String get operationNote => 'Нотатка';

  @override
  String get operationSource => 'Джерело';

  @override
  String get operationSourceManual => 'Ручне введення';

  @override
  String get operationKind => 'Вид';

  @override
  String get operationAmount => 'Сума';

  @override
  String get operationAmountInvalid => 'Додатне число, наприклад 120.50';

  @override
  String get operationDate => 'Дата (РРРР-ММ-ДД)';

  @override
  String get operationDeleteConfirm =>
      'Видалити операцію? Це не можна скасувати.';

  @override
  String get operationReadOnlyHint =>
      'Суму операції з підключення змінити не можна; доступні категорія та нотатка.';

  @override
  String get operationKindIncome => 'Дохід';

  @override
  String get operationKindExpense => 'Витрата';

  @override
  String get operationKindTransfer => 'Переказ';

  @override
  String get operationKindTrade => 'Угода';

  @override
  String get operationKindFee => 'Комісія';

  @override
  String get operationKindAdjustment => 'Коригування';

  @override
  String get categorySourceUser => 'вибрано вручну';

  @override
  String get categorySourceRule => 'за правилом';

  @override
  String get categorySourceConnector => 'за кодом MCC';

  @override
  String get categorySourceDefault => 'не розібрано';

  @override
  String get categorySourceNone => 'без категорії';

  @override
  String categoriesOfProfile(String name) {
    return 'Категорії: $name';
  }

  @override
  String rulesOfProfile(String name) {
    return 'Правила: $name';
  }

  @override
  String get categoriesEmpty => 'Категорій немає';

  @override
  String get categorySystem => 'системна';

  @override
  String get categoryCreate => 'Нова категорія';

  @override
  String categoryCreateIn(String name) {
    return 'Нова категорія в «$name»';
  }

  @override
  String get categoryAddChild => 'Додати підкатегорію';

  @override
  String categoryDeleteConfirm(String name) {
    return 'Видалити категорію «$name»? Її операції перейдуть до батьківської, її правила буде видалено.';
  }

  @override
  String get rulesEmpty => 'Правил немає';

  @override
  String get ruleCreate => 'Нове правило';

  @override
  String get ruleEdit => 'Змінити правило';

  @override
  String get ruleApply => 'Застосувати до минулих';

  @override
  String ruleApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Змінено $count операції',
      many: 'Змінено $count операцій',
      few: 'Змінено $count операції',
      one: 'Змінено $count операцію',
    );
    return '$_temp0';
  }

  @override
  String get ruleDeleteConfirm =>
      'Видалити правило? Уже призначені категорії залишаться.';

  @override
  String get ruleCategory => 'Категорія призначення';

  @override
  String get ruleCategoryRequired => 'Виберіть категорію';

  @override
  String get ruleCounterparty => 'Контрагент';

  @override
  String get ruleMcc => 'MCC';

  @override
  String get ruleMccInvalid => 'Чотири цифри';

  @override
  String get ruleDescription => 'Опис містить';

  @override
  String get ruleMatchRequired => 'Вкажіть хоча б одну умову';

  @override
  String get rulePriority => 'Пріоритет';

  @override
  String get rulePriorityHint => 'Менше число перевіряється раніше';

  @override
  String get rulePriorityInvalid => 'Ціле число';

  @override
  String ruleCounterpartyIs(String value) {
    return 'контрагент «$value»';
  }

  @override
  String ruleMccIs(String value) {
    return 'MCC $value';
  }

  @override
  String ruleDescriptionHas(String value) {
    return 'опис містить «$value»';
  }

  @override
  String ruleAccountIs(String value) {
    return 'рахунок «$value»';
  }

  @override
  String rulePriorityIs(int value) {
    return 'пріоритет $value';
  }

  @override
  String get overviewCapital => 'Капітал';

  @override
  String overviewCapitalLabel(String amount) {
    return 'Капітал: $amount';
  }

  @override
  String overviewRatesDate(String date) {
    return 'За курсами НБУ на $date';
  }

  @override
  String get overviewRatesUnavailable =>
      'Курси зараз недоступні, тому загальну суму не пораховано. Нижче — залишки рахунків у їхніх валютах.';

  @override
  String get overviewRecent => 'Останні операції';

  @override
  String get overviewAllOperations => 'Усі';

  @override
  String get moreTransfers => 'Перекази';

  @override
  String get linksSuggestedOnly => 'Лише пропозиції';

  @override
  String get linksEmpty => 'Переказів немає.';

  @override
  String get linksNone => 'Не пов’язана з іншими операціями.';

  @override
  String get linkKindProfitWithdrawal => 'Виведення прибутку';

  @override
  String get linkKindDividends => 'Дивіденди';

  @override
  String get linkKindSalary => 'Зарплата';

  @override
  String get linkKindOther => 'Інше';

  @override
  String get linkStatusSuggested => 'Пропозиція';

  @override
  String get linkStatusAuto => 'Пов’язано автоматично';

  @override
  String get linkStatusConfirmed => 'Підтверджено';

  @override
  String get linkStatusRejected => 'Відхилено';

  @override
  String get linkStatusBroken => 'Розірвано';

  @override
  String get linkTypeTransfer => 'Переказ між рахунками';

  @override
  String get linkTypeInterProfile => 'Між профілями';

  @override
  String get linkConfirm => 'Підтвердити';

  @override
  String get linkReject => 'Відхилити';

  @override
  String get linkBreak => 'Розірвати';

  @override
  String get linkBreakConfirm =>
      'Розірвати зв’язок? Операції повернуться до своїх категорій.';

  @override
  String get linkActions => 'Дії';

  @override
  String get linkCreateTitle => 'Переказ між профілями';

  @override
  String get linkCreate => 'Пов’язати з іншим профілем';

  @override
  String get linkProfile => 'Профіль';

  @override
  String get linkProfileRequired => 'Оберіть профіль';

  @override
  String get linkOperation => 'Операція';

  @override
  String get linkOperationRequired => 'Оберіть операцію';

  @override
  String get linkKind => 'Вид';

  @override
  String get linkKindRequired => 'Оберіть вид';

  @override
  String get reconciliationScopeAll => 'Усі рахунки';

  @override
  String get reconciliationScopeInTransit => 'В дорозі';

  @override
  String get reconciliationScopeAcquiring => 'Розрахунки з еквайрингом';

  @override
  String get reconciliationScopeInterProfile => 'Розрахунки з іншими профілями';

  @override
  String get reconciliationEmpty => 'Усе звірено.';

  @override
  String reconciliationAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days днів',
      few: '$days дні',
      one: '$days день',
      zero: 'Сьогодні',
    );
    return '$_temp0';
  }

  @override
  String get importTitle => 'Імпорт виписки';

  @override
  String get importExpired =>
      'Попередній перегляд застарів. Завантажте файл ще раз.';

  @override
  String get importNoAccounts =>
      'Імпорт можливий лише на ручний рахунок. Створіть його в «Профілях».';

  @override
  String get importFormat => 'Формат';

  @override
  String get importFormatCsv => 'CSV';

  @override
  String get importFormatPrivat24 => 'Виписка Приват24 (XLSX)';

  @override
  String get importPick => 'Обрати файл';

  @override
  String get importNoFile => 'Файл не обрано';

  @override
  String get importUpload => 'Прочитати';

  @override
  String importCounts(int newCount, int duplicate, int invalid) {
    return 'Нових: $newCount · дублікатів: $duplicate · з помилками: $invalid';
  }

  @override
  String get importRows => 'Рядки';

  @override
  String importPost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Провести $count операції',
      many: 'Провести $count операцій',
      few: 'Провести $count операції',
      one: 'Провести $count операцію',
    );
    return '$_temp0';
  }

  @override
  String get importMapping => 'Стовпці файлу';

  @override
  String get importColumnNone => '—';

  @override
  String get importReread => 'Прочитати ще раз';

  @override
  String get importColumnDate => 'Дата';

  @override
  String get importColumnAmount => 'Сума';

  @override
  String get importColumnDebit => 'Витрата';

  @override
  String get importColumnCredit => 'Надходження';

  @override
  String get importColumnCurrency => 'Валюта';

  @override
  String get importColumnDescription => 'Опис';

  @override
  String get importColumnCounterparty => 'Контрагент';

  @override
  String get importColumnExternalId => 'Ідентифікатор банку';

  @override
  String get importStatusNew => 'Нова';

  @override
  String get importStatusDuplicate => 'Дублікат';

  @override
  String get importStatusInvalid => 'Помилка';

  @override
  String get importReasonDateMissing => 'немає дати';

  @override
  String get importReasonDateInvalid => 'дата не читається';

  @override
  String get importReasonAmountMissing => 'немає суми';

  @override
  String get importReasonAmountInvalid => 'сума не читається';

  @override
  String get importReasonAmountZero => 'нульова сума';

  @override
  String get importReasonDebitAndCredit => 'заповнені і витрата, і надходження';

  @override
  String get importReasonCurrencyInvalid => 'невідома валюта';

  @override
  String get importReasonCurrencyMismatch => 'валюта не збігається з рахунком';

  @override
  String get importReasonCurrencyMissing => 'не вказано валюту рядка';

  @override
  String get importCurrency => 'Валюта рядків';

  @override
  String get importCurrencyFromFile => 'Зі стовпця «Валюта» файлу';

  @override
  String get importReasonScaleExceeded => 'забагато знаків після коми';

  @override
  String get importReasonMappingIncomplete => 'не вказано стовпці дати чи суми';

  @override
  String get importReasonAlreadyImported => 'вже є на рахунку';

  @override
  String get importReasonRepeatedInFile => 'повторюється у файлі';

  @override
  String importLine(int line) {
    return 'рядок $line';
  }

  @override
  String importPosted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Проведено $count операції',
      many: 'Проведено $count операцій',
      few: 'Проведено $count операції',
      one: 'Проведено $count операцію',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(int duplicate, int invalid) {
    return 'Пропущено дублікатів: $duplicate, з помилками: $invalid';
  }

  @override
  String get importToOperations => 'До операцій';

  @override
  String get connectionsAdd => 'Підключити банк';

  @override
  String get connectionsEmpty => 'Підключень ще немає.';

  @override
  String get connectionsSelectHint => 'Оберіть підключення ліворуч.';

  @override
  String get connectionsCatalogTitle => 'Оберіть провайдера';

  @override
  String get connectionsCatalogEmpty => 'Сервер поки не пропонує провайдерів.';

  @override
  String connectTitle(String name) {
    return 'Підключення: $name';
  }

  @override
  String get connectToken => 'Токен';

  @override
  String get connectRequestId => 'Ідентифікатор запиту';

  @override
  String get connectAddress => 'Публічна адреса';

  @override
  String get connectFieldRequired => 'Заповніть поле';

  @override
  String get connectHintToken =>
      'Створіть токен доступу в кабінеті провайдера й вставте його сюди. Він зберігається лише зашифрованим на сервері.';

  @override
  String get connectHintTokenRequestId =>
      'Вставте токен та ідентифікатор запиту з кабінету провайдера. Вони зберігаються лише зашифрованими на сервері.';

  @override
  String get connectHintAddress =>
      'Вставте публічну адресу гаманця: вона дає змогу лише читати дані.';

  @override
  String get connectKindUnsupported =>
      'Ця версія застосунку не вміє підключати такого провайдера. Оновіть застосунок.';

  @override
  String get connectSubmit => 'Підключити';

  @override
  String get connectionMark => 'підключено';

  @override
  String get assignTitle => 'Рахунки підключення';

  @override
  String get assignHint =>
      'Оберіть для кожного рахунку профіль або не додавайте його.';

  @override
  String get assignIgnore => 'Не додавати';

  @override
  String assignProfileFor(String name) {
    return 'Профіль для «$name»';
  }

  @override
  String get assignNone => 'Провайдер не знайшов рахунків.';

  @override
  String get assignEdit => 'Рахунки';

  @override
  String get connectionStatusActive => 'Працює';

  @override
  String get connectionStatusActiveHint => 'Операції надходять автоматично.';

  @override
  String get connectionStatusNeedsReauth => 'Потрібен повторний вхід';

  @override
  String get connectionStatusNeedsReauthHint =>
      'Провайдер відхилив дані входу. Синхронізацію зупинено, доки ви не підключитеся знову.';

  @override
  String get connectionStatusRateLimited => 'Провайдер просить зачекати';

  @override
  String get connectionStatusRateLimitedHint =>
      'Наступна синхронізація почнеться, щойно провайдер дозволить.';

  @override
  String get connectionStatusError => 'Помилка синхронізації';

  @override
  String get connectionStatusErrorHint =>
      'Остання синхронізація не вдалася. Спробуйте синхронізувати ще раз.';

  @override
  String get connectionStatusDisabled => 'Вимкнено';

  @override
  String get connectionStatusDisabledHint =>
      'Підключення вимкнено, операції не надходять.';

  @override
  String get connectionStatusUnknownHint =>
      'Цей стан незнайомий цій версії застосунку.';

  @override
  String get connectionReauth => 'Ввести дані знову';

  @override
  String get connectionSync => 'Синхронізувати';

  @override
  String connectionLastSync(String when) {
    return 'Остання синхронізація: $when';
  }

  @override
  String connectionNextSync(String when) {
    return 'Наступна синхронізація: $when';
  }

  @override
  String get connectionNeverSynced => 'Ще не синхронізовано';

  @override
  String get syncQueued => 'Синхронізація в черзі…';

  @override
  String get syncRunning => 'Синхронізація триває…';

  @override
  String syncSucceeded(int posted, int duplicates) {
    return 'Синхронізовано. Нових операцій: $posted, уже були: $duplicates';
  }

  @override
  String syncFailed(String code) {
    return 'Синхронізація не вдалася ($code)';
  }

  @override
  String connectionDeleteTitle(String name) {
    return 'Видалити підключення «$name»?';
  }

  @override
  String get connectionDeleteQuestion =>
      'Що зробити із завантаженими операціями?';

  @override
  String get connectionDeleteKeep => 'Залишити як архів';

  @override
  String get connectionDeleteKeepHint =>
      'Рахунки й операції залишаться в архіві лише для читання.';

  @override
  String get connectionDeleteAll => 'Видалити разом';

  @override
  String get connectionDeleteAllHint =>
      'Рахунки підключення та всі їхні операції буде видалено.';

  @override
  String syncProgress(int fetched, int posted) {
    return 'Синхронізація… Отримано операцій: $fetched, нових: $posted';
  }

  @override
  String get reauthMismatchHint =>
      'Ці дані належать іншому клієнту банку, тож до цього підключення їх не додати. Їх можна підключити як нове підключення.';

  @override
  String get reauthConnectNew => 'Нове підключення';

  @override
  String get connectHintPrivat24 =>
      'У Приват24 для бізнесу відкрийте «Інтеграція (Автоклієнт)» → «Підключити API». У «Обмеження по сервісам» залиште лише «Отримання балансів і транзакцій за рахунками», тоді токен дає змогу лише читати. Вставте токен сюди: він зберігається лише зашифрованим на сервері.';

  @override
  String get connectHintMonobankQr =>
      'Створіть токен в особистому кабінеті monobank для бізнесу (web.monobank.ua) і вставте його сюди. Fynona лише читає платежі еквайрингу; токен зберігається лише зашифрованим на сервері.';

  @override
  String get connectHintLicensePin =>
      'Вкажіть ключ ліцензії каси й PIN-код касира з кабінету Checkbox або логін і пароль касира. Fynona лише читає чеки; дані зберігаються лише зашифрованими на сервері.';

  @override
  String get connectByLicense => 'Ключ і PIN';

  @override
  String get connectByLogin => 'Логін і пароль';

  @override
  String get connectLicenseKey => 'Ключ ліцензії каси';

  @override
  String get connectPinCode => 'PIN-код касира';

  @override
  String get connectLogin => 'Логін касира';

  @override
  String get connectPassword => 'Пароль касира';

  @override
  String get connectTestMode => 'Тестова каса';

  @override
  String get connectTestModeHint =>
      'Лише для тестового середовища провайдера: тоді завантажуються й тестові чеки.';

  @override
  String get acquiringTitle => 'Еквайринг';

  @override
  String get acquiringGross => 'Сума платежу';

  @override
  String get acquiringFee => 'Комісія';

  @override
  String get acquiringNet => 'До виплати';

  @override
  String get acquiringRrn => 'RRN';

  @override
  String get acquiringApprovalCode => 'Код авторизації';

  @override
  String get acquiringQrDesk => 'Каса QR';

  @override
  String get acquiringSettlement => 'Виплата';

  @override
  String get acquiringSettlementOpen => 'Відкрити операцію виплати';

  @override
  String get acquiringUnsettled => 'Ще не виплачено';

  @override
  String get linkTypeAcquiring => 'Виплата еквайрингу';

  @override
  String get linkLegOpen => 'Відкрити операцію';

  @override
  String get receiptTitle => 'Чек';

  @override
  String get receiptTotal => 'Сума чека';

  @override
  String get receiptFiscalCode => 'Фіскальний номер';

  @override
  String get receiptPayments => 'Оплата';

  @override
  String get receiptMethodCash => 'Готівка';

  @override
  String get receiptMethodCard => 'Картка';

  @override
  String get receiptTypeSell => 'Продаж';

  @override
  String get receiptTypeReturn => 'Повернення';

  @override
  String get receiptTypeServiceIn => 'Службове внесення';

  @override
  String get receiptTypeServiceOut => 'Службова видача';

  @override
  String get reconciliationScopeReceipts => 'Чеки без платежу';

  @override
  String get reconciliationReceiptsEmpty =>
      'Усі чеки з карткою знайшли свої платежі.';

  @override
  String get investmentsEmpty =>
      'Рахунків зберігання ще немає. Додайте брокерський рахунок або гаманець в інвестиційному профілі.';

  @override
  String get investmentsSelectHint => 'Оберіть рахунок, щоб побачити позиції';

  @override
  String get investmentsConnected =>
      'Підключений рахунок: операції надходять із джерела, вручну їх не додати.';

  @override
  String get investmentsAddOperation => 'Додати операцію';

  @override
  String get investmentsHoldings => 'Позиції';

  @override
  String get investmentsHoldingsEmpty => 'Позицій поки немає.';

  @override
  String investmentsQuantity(String quantity) {
    return 'Кількість: $quantity';
  }

  @override
  String investmentsPrice(String price, String source, String date) {
    return 'Ціна: $price · $source, $date';
  }

  @override
  String get investmentsUnpriced => 'Без ціни';

  @override
  String investmentsValue(String value) {
    return 'Вартість: $value';
  }

  @override
  String investmentsCostBasis(String cost) {
    return 'Собівартість: $cost';
  }

  @override
  String investmentsPnl(String pnl) {
    return 'Нереалізований результат: $pnl';
  }

  @override
  String get investmentsLots => 'Лоти (FIFO)';

  @override
  String get investmentsLotsEmpty => 'Відкритих лотів немає.';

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
  String get investmentsSales => 'Продажі';

  @override
  String investmentsSale(String date, String quantity, String proceeds) {
    return '$date · $quantity · виручка $proceeds';
  }

  @override
  String investmentsRealized(String pnl) {
    return 'Реалізований результат: $pnl';
  }

  @override
  String investmentsOversold(String quantity) {
    return 'Продано більше, ніж було в лотах: $quantity';
  }

  @override
  String get investmentsPrices => 'Історія цін';

  @override
  String get investmentsPricesEmpty => 'Цін ще немає.';

  @override
  String investmentsPriceRow(String date, String price, String source) {
    return '$date · $price · $source';
  }

  @override
  String get investmentsAddPrice => 'Додати ціну';

  @override
  String get investmentsProviderPriced =>
      'Ціну цього інструмента надає джерело.';

  @override
  String get priceSourceManual => 'вручну';

  @override
  String get priceSourceNbu => 'НБУ';

  @override
  String get priceSourceGlobal => 'налаштування';

  @override
  String get priceSourceIdentity => 'валюта';

  @override
  String get instrumentClassStock => 'Акції';

  @override
  String get instrumentClassBond => 'Облігації';

  @override
  String get instrumentClassEtf => 'ETF';

  @override
  String get instrumentClassFund => 'Фонди';

  @override
  String get instrumentClassMetal => 'Метали';

  @override
  String get instrumentClassCrypto => 'Криптовалюта';

  @override
  String get instrumentClassOther => 'Інше';

  @override
  String get assetsMoney => 'Гроші';

  @override
  String get investmentTypeBuy => 'Купівля';

  @override
  String get investmentTypeSell => 'Продаж';

  @override
  String get investmentTypeDividend => 'Дивіденди';

  @override
  String get investmentTypeSplit => 'Спліт';

  @override
  String get investmentType => 'Тип';

  @override
  String get investmentInstrument => 'Інструмент';

  @override
  String get investmentInstrumentRequired => 'Оберіть інструмент';

  @override
  String get investmentQuantity => 'Кількість';

  @override
  String get investmentSplitQuantity => 'Зміна кількості (зі знаком)';

  @override
  String get investmentSplitInvalid => 'Число зі знаком, напр. 10 або -5';

  @override
  String get investmentAmount => 'Сума';

  @override
  String get investmentCommission => 'Комісія (необов\'язково)';

  @override
  String get investmentWithheld => 'Утриманий податок (необов\'язково)';

  @override
  String get instrumentCreate => 'Новий інструмент';

  @override
  String get instrumentClass => 'Клас';

  @override
  String get instrumentName => 'Назва';

  @override
  String get instrumentScale => 'Знаків після коми (0–18)';

  @override
  String get instrumentScaleInvalid => 'Ціле число від 0 до 18';

  @override
  String get instrumentIdentifier => 'Ідентифікатор';

  @override
  String get instrumentByIsin => 'ISIN';

  @override
  String get instrumentByTicker => 'Тікер і біржа';

  @override
  String get instrumentByToken => 'Токен у мережі';

  @override
  String get instrumentTicker => 'Тікер';

  @override
  String get instrumentExchange => 'Біржа (необов\'язково)';

  @override
  String get instrumentNetwork => 'Мережа, напр. ethereum';

  @override
  String get instrumentContract => 'Контракт (порожньо для нативної монети)';

  @override
  String get instrumentFieldRequired => 'Обов\'язкове поле';

  @override
  String get instrumentDuplicate => 'Такий інструмент уже є';

  @override
  String get priceCreateTitle => 'Ціна інструмента';

  @override
  String get priceAmount => 'Ціна за одиницю';

  @override
  String overviewHoldingsPart(String amount) {
    return 'З них інвестиції: $amount';
  }

  @override
  String overviewUnpriced(int count) {
    return 'Інструментів без ціни, не враховано: $count';
  }

  @override
  String get overviewStructure => 'Структура активів';

  @override
  String overviewStructureLabel(String name, String amount, int percent) {
    return '$name: $amount, $percent відсотків';
  }

  @override
  String overviewShare(int percent) {
    return '$percent %';
  }

  @override
  String get connectHintIbkr =>
      'Fynona читає звіти Interactive Brokers через Flex Web Service: лише читання, без доступу до торгівлі. Налаштуйте його в Client Portal:';

  @override
  String get ibkrStepToken =>
      'Performance & Reports → Flex Queries → Flex Web Service Configuration: увімкніть сервіс і створіть токен. Строк дії — від 6 годин до 1 року; коли він мине, підключення попросить новий токен. Обмеження за IP залиште порожнім: токен використовує сервер Fynona, а не ваш пристрій. Новий токен скасовує попередній.';

  @override
  String get ibkrStepQuery =>
      'Flex Queries → Activity Flex Query → «+»: увімкніть розділи Account Information, Cash Report, Cash Transactions, Corporate Actions, Open Positions, Financial Instrument Information і Trades, у кожному — усі поля. Оберіть для Trades — Execution; для Cash Transactions і Corporate Actions — Detail; для Open Positions — Summary.';

  @override
  String get ibkrStepFormat =>
      'Delivery Configuration: формат XML, період Last 365 Calendar Days, формат дати yyyyMMdd або yyyy-MM-dd. Збережіть запит.';

  @override
  String get ibkrStepPaste =>
      'Скопіюйте Query ID зі списку запитів і вставте його та токен нижче. Вони зберігаються лише зашифрованими на сервері.';

  @override
  String get ibkrToken => 'Flex-токен';

  @override
  String get ibkrQueryId => 'Query ID';

  @override
  String get ibkrErrorToken =>
      'IBKR не прийняв токен або Query ID: токен недійсний чи строк його дії минув. Створіть новий токен у Flex Web Service Configuration і перевірте Query ID.';

  @override
  String ibkrErrorRateLimit(int minutes) {
    return 'IBKR обмежує кількість запитів цього токена (до 10 на хвилину). Спробуйте знову через $minutes хв.';
  }

  @override
  String get ibkrErrorUnavailable =>
      'IBKR не відповів або відхилив запит. Найчастіше токен обмежено IP-адресою: створіть новий токен без обмеження за IP. Також перевірте, що Query ID — це Activity Flex Query цього рахунку. Інакше спробуйте пізніше.';

  @override
  String get connectHintWallet =>
      'Вставте публічну адресу гаманця: вона дає змогу лише читати баланс. Fynona читає монету мережі й популярні токени (USDT і USDC в Ethereum, USDT у Tron). У списках адреса показується скорочено.';

  @override
  String get walletNetwork => 'Мережа';

  @override
  String get networkBitcoin => 'Bitcoin';

  @override
  String get networkEthereum => 'Ethereum';

  @override
  String get networkTron => 'Tron';

  @override
  String walletAddressInvalid(String network) {
    return 'Це не адреса мережі $network. Перевірте, що її скопійовано повністю.';
  }

  @override
  String get investmentsConnect => 'Підключити IBKR або гаманець';

  @override
  String get investmentsConnectHint =>
      'Щоб підключити IBKR або гаманець, оберіть інвестиційний профіль або створіть його.';

  @override
  String get reconTitle => 'Звірка з джерелом';

  @override
  String reconRow(String book, String reported) {
    return 'Облік: $book · Джерело: $reported';
  }

  @override
  String reconReportedAt(String date) {
    return 'Дані джерела на $date';
  }

  @override
  String reconDifference(String difference) {
    return 'Різниця: $difference';
  }

  @override
  String get reconMatch => 'Збігається';

  @override
  String get reconMismatchHint =>
      'Кількість в обліку не збігається з даними джерела: частину операцій не завантажено або завантажено двічі. Синхронізуйте підключення; для IBKR перевірте, що Flex Query охоплює всі угоди, для гаманця — що ручні операції не дублюють синхронізовані.';

  @override
  String get reconNoReport =>
      'Джерело ще не повідомило кількість: синхронізуйте підключення.';

  @override
  String get discoveredTitle => 'Знайдено';

  @override
  String get discoveredHint =>
      'Токени, які синхронізація знайшла на гаманці. Відстежуйте токен, щоб він увійшов у капітал, або ігноруйте його.';

  @override
  String get discoveredEmpty => 'Нових токенів не знайдено.';

  @override
  String discoveredBalance(String quantity) {
    return 'Баланс: $quantity';
  }

  @override
  String get discoveredTrack => 'Відстежувати';

  @override
  String get discoveredIgnore => 'Ігнорувати';

  @override
  String get discoveredRestore => 'Повернути';

  @override
  String discoveredTrackLabel(String symbol) {
    return 'Відстежувати $symbol';
  }

  @override
  String discoveredIgnoreLabel(String symbol) {
    return 'Ігнорувати $symbol';
  }

  @override
  String discoveredRestoreLabel(String symbol) {
    return 'Повернути $symbol';
  }

  @override
  String discoveredIgnored(int count) {
    return 'Проігноровані: $count';
  }

  @override
  String discoveredWaiting(int count) {
    return 'Знайдені токени чекають рішення: $count';
  }

  @override
  String get investmentsEstimated => 'оціночна';

  @override
  String get investmentsEstimatedHint =>
      'Оціночна собівартість: приріст балансу гаманця за ціною на момент знімка, а не ціна купівлі.';

  @override
  String get portfolioTitle => 'Портфель';

  @override
  String portfolioOf(String name) {
    return 'Портфель «$name»';
  }

  @override
  String get portfolioSubtitle => 'Цільовий розподіл і ребалансування';

  @override
  String get portfolioAllocation => 'Розподіл: зараз і ціль';

  @override
  String portfolioTotal(String amount, String date) {
    return 'Оцінено інструментів: $amount на $date';
  }

  @override
  String get portfolioAllocationEmpty => 'Оцінених інструментів ще немає.';

  @override
  String portfolioCash(String amount) {
    return 'Гроші поза розподілом: $amount';
  }

  @override
  String get portfolioUnpriced => 'Не враховано';

  @override
  String portfolioUnpricedRow(String name, String quantity, String reason) {
    return '$name: $quantity — $reason';
  }

  @override
  String get portfolioNoPrice => 'немає ціни';

  @override
  String get portfolioNoRate => 'немає курсу валюти ціни';

  @override
  String portfolioRowLabel(
    String name,
    String value,
    String current,
    String target,
  ) {
    return '$name: $value, зараз $current відсотків, ціль $target відсотків';
  }

  @override
  String portfolioRowLabelNoTarget(String name, String value, String current) {
    return '$name: $value, зараз $current відсотків, без цілі';
  }

  @override
  String portfolioCurrent(String percent) {
    return 'Зараз: $percent %';
  }

  @override
  String portfolioTarget(String percent) {
    return 'Ціль: $percent %';
  }

  @override
  String get portfolioNoTarget => 'Без цілі';

  @override
  String get portfolioTargets => 'Цільовий розподіл';

  @override
  String get portfolioTargetsEmpty => 'Цілей ще немає.';

  @override
  String portfolioPercent(String percent) {
    return '$percent %';
  }

  @override
  String get portfolioEditTargets => 'Змінити цілі';

  @override
  String get portfolioBasis => 'Цілі за';

  @override
  String get portfolioBasisClass => 'класами інструментів';

  @override
  String get portfolioBasisInstrument => 'інструментами';

  @override
  String get portfolioNoInstruments => 'У портфелі ще немає інструментів.';

  @override
  String get portfolioWeightInvalid =>
      'Відсоток більше 0 і до 100, не більше 4 знаків після коми';

  @override
  String portfolioSum(String sum) {
    return 'Разом: $sum %';
  }

  @override
  String get portfolioSumNeeded => 'має бути рівно 100 %';

  @override
  String get calculatorTitle => 'Калькулятор ребалансування';

  @override
  String get calculatorNote =>
      'Це лише розрахунок: нічого не купується й не продається, податки не враховано.';

  @override
  String get calculatorNeedsTargets => 'Спершу задайте цілі.';

  @override
  String get calculatorMode => 'Режим';

  @override
  String get calculatorRebalance => 'Ребалансування';

  @override
  String get calculatorDeposit => 'Поповнення';

  @override
  String get calculatorWithdraw => 'Виведення';

  @override
  String get calculatorAmount => 'Сума';

  @override
  String get calculatorRun => 'Розрахувати';

  @override
  String get calculatorUpgrade =>
      'Калькулятор не входить у ваш тариф. Цілі можна задавати на будь-якому тарифі.';

  @override
  String calculatorTrades(String mode) {
    return 'Пропоновані угоди: $mode';
  }

  @override
  String get calculatorBalanced => 'Портфель уже відповідає цілям.';

  @override
  String calculatorBuy(String quantity, String name, String amount) {
    return 'Купити $quantity $name на $amount';
  }

  @override
  String calculatorSell(String quantity, String name, String amount) {
    return 'Продати $quantity $name на $amount';
  }

  @override
  String calculatorPrice(String price) {
    return 'Ціна: $price';
  }

  @override
  String calculatorTotals(String before, String after) {
    return 'Вартість: $before → $after';
  }

  @override
  String calculatorCashLeft(String amount) {
    return 'Залишок грошей: $amount';
  }

  @override
  String calculatorUnreachable(String name) {
    return 'Ціль «$name» недосяжна: немає інструмента з ціною';
  }

  @override
  String get portfolioPercentSign => '%';

  @override
  String moneyAccountProvisional(String amount) {
    return 'Попередні угоди: $amount — їх підтвердить наступна щоденна виписка, у різницю з банком вони не входять';
  }

  @override
  String reconProvisional(String quantity) {
    return 'З них попередні: $quantity — угоди за сьогодні, джерело ще їх не звітувало, тож у звірку вони не входять';
  }

  @override
  String investmentsProvisionalQuantity(String quantity) {
    return 'Попередня: $quantity — угоди за сьогодні, їх підтвердить наступна щоденна виписка';
  }

  @override
  String get investmentsProvisional => 'попередня';

  @override
  String get investmentsProvisionalHint =>
      'Попередня угода: IBKR підтвердив виконання, але щоденна виписка її ще не містить. Наступна виписка підтвердить угоду, виправить її суми або скасує.';

  @override
  String get ibkrStepConfirms =>
      'Необов\'язково, для угод за сьогодні: Flex Queries → Trade Confirmation Flex Query → «+»: увімкніть розділ Trade Confirmations з полями Account ID, Trade ID, Execution ID, Symbol, Asset Category, Currency, Buy/Sell, Quantity, Price, Commission, Date/Time і Trade Date (або всі поля); формат XML, період Today. Збережіть запит і вставте його Query ID у поле «Query ID підтверджень угод». Тоді угоди з\'являтимуться за кілька хвилин як попередні, а щоденна виписка їх підтвердить.';

  @override
  String get ibkrConfirmQueryId => 'Query ID підтверджень угод';

  @override
  String get ibkrConfirmQueryIdOptional =>
      'Query ID підтверджень угод (необов\'язково)';

  @override
  String get ibkrConfirmQueryIdKeep =>
      'Порожнє поле залишає збережений Query ID підтверджень без змін.';

  @override
  String get ibkrConfirmQueryIdDigits => 'Query ID складається лише з цифр.';

  @override
  String get ibkrConfirmsHint =>
      'Додайте Trade Confirmation Flex Query, щоб угоди за сьогодні з\'являлися одразу як попередні. IBKR перевіряє запити разом із токеном, тож введіть токен і Query ID звіту ще раз:';

  @override
  String get connectionAddConfirms => 'Додати для угод за сьогодні';

  @override
  String get analyticsPrevMonth => 'Попередній місяць';

  @override
  String get analyticsNextMonth => 'Наступний місяць';

  @override
  String analyticsPeriodLabel(String period) {
    return 'Період: $period. Обрати інший';
  }

  @override
  String get analyticsCurrency => 'Валюта показу';

  @override
  String get analyticsCurrencyDefault => 'Моя валюта';

  @override
  String get analyticsProfileReport => 'Звіт профілю';

  @override
  String get analyticsCashFlow => 'Грошовий потік';

  @override
  String get analyticsCategories => 'Категорії';

  @override
  String get analyticsCapitalTrend => 'Динаміка капіталу';

  @override
  String get analyticsFopTurnover => 'Оборот ФОП';

  @override
  String get analyticsEmpty => 'За цей період операцій немає';

  @override
  String get analyticsCapitalEmpty => 'За цей період даних про капітал немає';

  @override
  String analyticsFlowSummary(String inflow, String outflow, String net) {
    return 'Надходження $inflow · витрати $outflow · різниця $net';
  }

  @override
  String analyticsBucketLabel(
    String period,
    String inflow,
    String outflow,
    String net,
  ) {
    return '$period: надходження $inflow, витрати $outflow, різниця $net';
  }

  @override
  String analyticsInterProfile(String inflow, String outflow) {
    return 'Між профілями: надійшло $inflow, передано $outflow';
  }

  @override
  String analyticsPointLabel(String date, String total) {
    return '$date: капітал $total';
  }

  @override
  String analyticsCapitalLast(String total) {
    return 'На кінець періоду: $total';
  }

  @override
  String get analyticsExpense => 'Витрати';

  @override
  String get analyticsIncome => 'Надходження';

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
    return '$revenue з $limit';
  }

  @override
  String get analyticsFopOk => 'У межах ліміту';

  @override
  String get analyticsFopWarning => 'Понад 80 % ліміту';

  @override
  String get analyticsFopExceeded => 'Ліміт перевищено';

  @override
  String analyticsFopLabel(
    String name,
    String regime,
    String revenue,
    String limit,
    String percent,
    String state,
  ) {
    return '$name, $regime: оборот $revenue з ліміту $limit, $percent %. $state';
  }

  @override
  String analyticsFopNotFop(String name) {
    return '$name: це не профіль ФОП';
  }

  @override
  String analyticsFopNoRegime(String name) {
    return '$name: на цю дату не вказано групу оподаткування';
  }

  @override
  String analyticsFopNoLimit(String name) {
    return '$name: для цієї групи ліміту обороту немає';
  }

  @override
  String analyticsFopNoLimitVersion(String name) {
    return '$name: ліміт на цей рік ще не внесено';
  }

  @override
  String analyticsPartialRates(String list) {
    return 'Неповні дані: немає курсів $list';
  }

  @override
  String analyticsPartialPrices(String list) {
    return 'Неповні дані: немає цін $list';
  }

  @override
  String analyticsListMore(String list, String count) {
    return '$list та ще $count';
  }

  @override
  String operationsTotalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count операції',
      many: '$count операцій',
      few: '$count операції',
      one: '$count операція',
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
    return '$currency: надходження $inflow, витрати $outflow, разом $net';
  }

  @override
  String operationsTotalsDisplay(String inflow, String outflow, String net) {
    return 'Усього: надходження $inflow, витрати $outflow, разом $net';
  }

  @override
  String moneyAccountReportedMore(String reported, String difference) {
    return 'Банк: $reported · у банку на $difference більше';
  }

  @override
  String moneyAccountReportedLess(String reported, String difference) {
    return 'Банк: $reported · у банку на $difference менше';
  }

  @override
  String moneyAccountReportedMatch(String reported) {
    return 'Банк: $reported · збігається з обліком';
  }

  @override
  String analyticsFopTitle(String name, String regime) {
    return '$name · $regime';
  }

  @override
  String get dashboardWidgets => 'Віджети';

  @override
  String get dashboardEdit => 'Налаштувати віджети';

  @override
  String get dashboardDone => 'Готово';

  @override
  String get dashboardAdd => 'Додати віджет';

  @override
  String dashboardRemove(String name) {
    return 'Прибрати: $name';
  }

  @override
  String dashboardMoveUp(String name) {
    return 'Вище: $name';
  }

  @override
  String dashboardMoveDown(String name) {
    return 'Нижче: $name';
  }

  @override
  String get dashboardConflict =>
      'Віджети змінено в іншому місці. Показано нову версію — повторіть зміну.';

  @override
  String get dashboardEmpty =>
      'Віджетів немає. Додайте їх у налаштуваннях віджетів.';

  @override
  String get dashboardPortfolio => 'Структура портфеля';

  @override
  String get dashboardUnreconciled => 'Незвірене';

  @override
  String get dashboardConnections => 'Підключення';

  @override
  String get dashboardPeriodMonth => 'цей місяць';

  @override
  String get dashboardPeriodQuarter => '3 місяці';

  @override
  String get dashboardPeriodYear => '12 місяців';

  @override
  String dashboardTitlePeriod(String title, String period) {
    return '$title · $period';
  }

  @override
  String dashboardUnreconciledCount(String count) {
    return 'Чекають звірки: $count';
  }

  @override
  String get dashboardUnreconciledNone => 'Усе звірено';

  @override
  String get dashboardOpen => 'Відкрити';

  @override
  String dashboardConnectionsSummary(String active, String attention) {
    return 'Працюють: $active · Потребують уваги: $attention';
  }

  @override
  String get dashboardConnectionsNone => 'Підключень немає';

  @override
  String dashboardWidgetLabel(String title, String summary) {
    return 'Віджет «$title»: $summary';
  }

  @override
  String dashboardCategoriesSummary(String name, String amount) {
    return 'Найбільші витрати: $name, $amount';
  }

  @override
  String dashboardRecentSummary(String count) {
    return 'Операцій: $count';
  }

  @override
  String get notificationsKinds => 'Що надсилати';

  @override
  String get notificationsConnectionAttention => 'Підключення потребує уваги';

  @override
  String get notificationsFopLimit => 'Ліміт доходу ФОП';

  @override
  String get notificationsLargeInflow => 'Велике надходження';

  @override
  String get notificationsExportReady => 'Експорт готовий';

  @override
  String get notificationsThreshold => 'Поріг великого надходження';

  @override
  String get notificationsThresholdAmount => 'Сума';

  @override
  String get notificationsThresholdCurrency => 'Валюта';

  @override
  String get notificationsThresholdHint => 'Порожньо — без порогу';

  @override
  String get notificationsThresholdInvalid =>
      'Додатне число, не більше двох знаків після крапки, наприклад 5000.50';

  @override
  String notificationsThresholdCurrent(String amount) {
    return 'Поточний поріг: $amount';
  }

  @override
  String get notificationsConflict =>
      'Налаштування змінено в іншому місці. Дані оновлено — внесіть зміни ще раз.';

  @override
  String get notificationsPushOff =>
      'Push-сповіщення на цьому пристрої не дозволені. Події все одно з’являться у застосунку.';

  @override
  String get notificationsPushAllow => 'Дозволити сповіщення';

  @override
  String get notificationsPushUnavailable =>
      'На цьому пристрої push-сповіщень немає. Події з’являться у застосунку.';

  @override
  String get inboxEmpty => 'Сповіщень поки немає';

  @override
  String get inboxReadAll => 'Прочитати все';

  @override
  String inboxUnreadItem(String title) {
    return 'Непрочитане: $title';
  }

  @override
  String inboxUnreadLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочитаного',
      many: '$count непрочитаних',
      few: '$count непрочитані',
      one: '$count непрочитане',
    );
    return '$name, $_temp0';
  }

  @override
  String inboxBannerLabel(String title, String body) {
    return 'Нове сповіщення: $title\n$body';
  }
}
