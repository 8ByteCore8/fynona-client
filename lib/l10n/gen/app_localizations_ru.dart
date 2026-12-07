// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Fynona';

  @override
  String get navOverview => 'Обзор';

  @override
  String get navOperations => 'Операции';

  @override
  String get navAnalytics => 'Аналитика';

  @override
  String get navMore => 'Ещё';

  @override
  String get navLandmark => 'Основная навигация';

  @override
  String get profileAll => 'Все профили';

  @override
  String profileSwitcherLabel(String name) {
    return 'Профиль: $name. Сменить профиль';
  }

  @override
  String get profileSheetTitle => 'Профиль';

  @override
  String get moreProfiles => 'Профили';

  @override
  String get moreConnections => 'Подключения и счета';

  @override
  String get moreCategories => 'Категории и правила';

  @override
  String get moreReconciliation => 'Сверка';

  @override
  String get moreInvestments => 'Инвестиции';

  @override
  String get moreExports => 'Выгрузки';

  @override
  String get exportsEmpty => 'Выгрузок пока нет.';

  @override
  String exportRowTitle(String format, String created) {
    return '$format · $created';
  }

  @override
  String get exportsNew => 'Новая выгрузка';

  @override
  String get exportAction => 'Выгрузить';

  @override
  String get exportFormat => 'Формат';

  @override
  String get exportProfile => 'Профиль';

  @override
  String get exportProfileAll => 'Все профили';

  @override
  String exportFormatLocked(String format) {
    return '$format: нет в вашем тарифе';
  }

  @override
  String get exportStatusQueued => 'В очереди';

  @override
  String get exportStatusRunning => 'Готовим файл…';

  @override
  String exportStatusReady(int rows) {
    return 'Готово, строк: $rows';
  }

  @override
  String get exportTooLarge =>
      'Слишком много операций: больше 50 000. Сузьте период или фильтры.';

  @override
  String get exportFailed => 'Не удалось подготовить файл. Попробуйте ещё раз.';

  @override
  String get exportGone => 'Файл больше не хранится. Начните новую выгрузку.';

  @override
  String get exportStarted => 'Выгрузка начата: файл появится в списке.';

  @override
  String get moreSubscription => 'Подписка';

  @override
  String get moreSecurity => 'Безопасность';

  @override
  String get moreNotifications => 'Уведомления';

  @override
  String get moreNotificationSettings => 'Настройки уведомлений';

  @override
  String get moreAbout => 'О приложении';

  @override
  String get moreAppearance => 'Внешний вид';

  @override
  String get settingsNoGlass => 'Без стекла';

  @override
  String get settingsNoGlassHint => 'Непрозрачные панели вместо размытия';

  @override
  String get settingsHighContrast => 'Высокий контраст';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get connectionLost => 'Нет связи с сервером';

  @override
  String get appOutdatedTitle => 'Приложение устарело';

  @override
  String get appOutdatedMessage =>
      'Обновите приложение, чтобы продолжить работу.';

  @override
  String get appOutdatedReload => 'Перезагрузить';

  @override
  String get serverBehindTitle => 'Сервис обновляется';

  @override
  String get serverBehindMessage => 'Попробуйте позже.';

  @override
  String get serverBehindRetry => 'Повторить';

  @override
  String get authEmail => 'Электронная почта';

  @override
  String get authPassword => 'Пароль';

  @override
  String get authNewPassword => 'Новый пароль (не меньше 8 символов)';

  @override
  String get authSignInTitle => 'Вход';

  @override
  String get authSignInAction => 'Войти';

  @override
  String get authSignUpTitle => 'Регистрация';

  @override
  String get authSignUpAction => 'Зарегистрироваться';

  @override
  String get authToSignUp => 'Нет аккаунта? Зарегистрироваться';

  @override
  String get authToSignIn => 'Уже есть аккаунт? Войти';

  @override
  String get authBackToSignIn => 'Ко входу';

  @override
  String get authForgotPassword => 'Забыли пароль?';

  @override
  String get authPasskeySignIn => 'Войти с ключом доступа';

  @override
  String get authAppleSignIn => 'Войти через Apple';

  @override
  String get authGoogleSignIn => 'Войти через Google';

  @override
  String get authSoon => 'Скоро';

  @override
  String get authPasskeyFailed => 'Не удалось войти с ключом доступа';

  @override
  String get authInvalidCredentials => 'Неверная почта или пароль';

  @override
  String get authEmailUnverified =>
      'Сначала подтвердите почту по ссылке из письма';

  @override
  String get authAccountBlocked =>
      'Аккаунт заблокирован. Обратитесь в поддержку';

  @override
  String get authRateLimited => 'Слишком много попыток. Попробуйте позже';

  @override
  String get authNetworkError => 'Нет связи с сервером. Попробуйте ещё раз';

  @override
  String get authUnknownError => 'Что-то пошло не так. Попробуйте ещё раз';

  @override
  String get authEmailInvalid => 'Введите адрес почты';

  @override
  String get authPasswordRequired => 'Введите пароль';

  @override
  String get authPasswordTooShort => 'Не меньше 8 символов';

  @override
  String get authVerifyPendingTitle => 'Проверьте почту';

  @override
  String authVerifyPendingMessage(String email) {
    return 'Мы отправили письмо на $email: в нём следующий шаг регистрации.';
  }

  @override
  String get authVerifyPendingInvite =>
      'Если регистрация здесь только по приглашениям, письмо объяснит, что делать дальше.';

  @override
  String get authVerifyPendingHint =>
      'Письма нет? Проверьте входящие и папку «Спам» или отправьте письмо ещё раз.';

  @override
  String get authResendAction => 'Отправить письмо ещё раз';

  @override
  String authResendCountdown(int seconds) {
    return 'Отправить ещё раз можно через $seconds с';
  }

  @override
  String get authResendSent =>
      'Если этот адрес ещё нужно подтвердить, мы отправили на него новое письмо. Прежние ссылки больше не действуют.';

  @override
  String get authSignUpAgain => 'Зарегистрироваться ещё раз';

  @override
  String get authVerifyTitle => 'Подтверждение почты';

  @override
  String get authVerifyDone => 'Почта подтверждена. Теперь можно войти';

  @override
  String get authLinkInvalid => 'Ссылка недействительна или устарела';

  @override
  String get authForgotTitle => 'Восстановление пароля';

  @override
  String get authForgotSend => 'Отправить ссылку';

  @override
  String get authForgotSent =>
      'Если аккаунт с этой почтой существует, мы отправили на неё ссылку для нового пароля.';

  @override
  String get authResetTitle => 'Новый пароль';

  @override
  String get authResetAction => 'Сохранить пароль';

  @override
  String get authResetDone => 'Пароль изменён. Войдите с новым паролем';

  @override
  String get authMfaTitle => 'Подтверждение входа';

  @override
  String get authMfaCode => 'Код из приложения аутентификации';

  @override
  String get authMfaRecoveryCode => 'Резервный код';

  @override
  String get authMfaUseRecovery => 'Использовать резервный код';

  @override
  String get authMfaUseCode => 'Использовать код из приложения';

  @override
  String get authMfaCodeInvalid => 'Введите 6 цифр';

  @override
  String get authMfaInvalid => 'Неверный код';

  @override
  String get authMfaExpired => 'Время вышло. Войдите ещё раз';

  @override
  String get authMfaAction => 'Подтвердить';

  @override
  String get authLoading => 'Восстановление сессии';

  @override
  String get authSignOut => 'Выйти';

  @override
  String get moreAccount => 'Аккаунт';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonClose => 'Закрыть';

  @override
  String get commonConfirm => 'Подтвердить';

  @override
  String get commonCopied => 'Скопировано';

  @override
  String get commonCopy => 'Копировать';

  @override
  String get commonDelete => 'Удалить';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonSave => 'Сохранить';

  @override
  String commonSavedTo(String where) {
    return 'Сохранено: $where';
  }

  @override
  String get commonSaveFailed => 'Не удалось сохранить файл';

  @override
  String get securitySessions => 'Сессии';

  @override
  String get securitySessionThisDevice => 'Это устройство';

  @override
  String get securitySessionUnknownDevice => 'Неизвестное устройство';

  @override
  String securitySessionLastUsed(String date) {
    return 'последний раз $date';
  }

  @override
  String get securitySessionRevoke => 'Завершить сессию';

  @override
  String get securitySessionsRevokeOthers => 'Выйти на других устройствах';

  @override
  String get securitySessionsRevokeOthersConfirm =>
      'Завершить все сессии, кроме этой? На других устройствах придётся войти снова.';

  @override
  String get securityTotp => 'Двухфакторная аутентификация';

  @override
  String get securityTotpOff => 'Выключена';

  @override
  String get securityTotpOffHint =>
      'Код из приложения-аутентификатора при входе';

  @override
  String get securityTotpOn => 'Включена';

  @override
  String securityRecoveryCodesLeft(int count) {
    return 'Резервных кодов осталось: $count';
  }

  @override
  String get securityTotpEnable => 'Включить';

  @override
  String get securityTotpDisable => 'Выключить 2FA';

  @override
  String get securityTotpDisableConfirm =>
      'Вход снова будет только по паролю. Подтвердите кодом из приложения или паролем.';

  @override
  String get securityTotpOrPassword => 'Или пароль';

  @override
  String get securityTotpRegenerate => 'Новые резервные коды';

  @override
  String get securityTotpRegenerateHint =>
      'Старые коды перестанут работать. Введите код из приложения.';

  @override
  String get securityTotpCode => 'Код из приложения';

  @override
  String get securityTotpCodeInvalid => 'Шесть цифр';

  @override
  String get securityPasskeys => 'Ключи доступа';

  @override
  String get securityPasskeysEmpty => 'Ключей доступа пока нет';

  @override
  String get securityPasskeyAdd => 'Добавить ключ доступа';

  @override
  String get securityPasskeyName => 'Название, например MacBook';

  @override
  String securityPasskeyCreated(String date) {
    return 'Добавлен $date';
  }

  @override
  String securityPasskeyDeleteConfirm(String name) {
    return 'Удалить ключ доступа «$name»? Войти с ним больше не получится.';
  }

  @override
  String get totpSetupTitle => 'Включение 2FA';

  @override
  String get totpSetupScan =>
      'Отсканируйте QR-код приложением-аутентификатором или введите ключ вручную, затем введите код, который оно покажет.';

  @override
  String get totpSetupQrLabel => 'QR-код для приложения-аутентификатора';

  @override
  String get totpSetupManualKey => 'Ключ для ввода вручную';

  @override
  String get recoveryCodesTitle => 'Резервные коды';

  @override
  String get recoveryCodesHint =>
      'Сохраните эти коды в надёжном месте: каждый один раз открывает вход без телефона. Больше они показаны не будут.';

  @override
  String get accountProfile => 'Профиль';

  @override
  String get accountDisplayName => 'Имя';

  @override
  String get accountLocale => 'Язык';

  @override
  String get accountCurrency => 'Валюта итогов';

  @override
  String get accountCurrencyInvalid =>
      'Код валюты из трёх латинских букв, например UAH';

  @override
  String get accountSaved => 'Сохранено';

  @override
  String get accountConflict =>
      'Аккаунт изменён в другом месте. Данные обновлены — внесите изменения ещё раз.';

  @override
  String get accountEmail => 'Почта';

  @override
  String accountEmailPending(String email) {
    return 'Ожидает подтверждения: $email. Откройте ссылку из письма.';
  }

  @override
  String get accountEmailChange => 'Изменить почту';

  @override
  String get accountEmailNew => 'Новая почта';

  @override
  String get accountReauthHint =>
      'Подтвердите, что это вы: пароль и, если 2FA включена, код или резервный код.';

  @override
  String get accountReauthCode => 'Код 2FA или резервный код';

  @override
  String get accountExport => 'Экспорт данных';

  @override
  String get accountExportHint => 'Архив всех ваших данных в формате JSON.';

  @override
  String get accountExportStart => 'Начать экспорт';

  @override
  String get accountExportPending => 'Готовим архив…';

  @override
  String get accountExportReady => 'Архив готов';

  @override
  String accountExportReadyUntil(String date) {
    return 'Архив готов, доступен до $date';
  }

  @override
  String get accountExportDownload => 'Скачать';

  @override
  String get accountExportFailed => 'Экспорт не удался. Попробуйте ещё раз.';

  @override
  String get accountExportExpired =>
      'Архив больше недоступен. Начните новый экспорт.';

  @override
  String get accountDanger => 'Удаление аккаунта';

  @override
  String get accountDelete => 'Удалить аккаунт';

  @override
  String get accountDeleteWarning =>
      'Аккаунт и все данные будут удалены навсегда. Это действие нельзя отменить.';

  @override
  String accountDeleteType(String email) {
    return 'Чтобы подтвердить, введите $email';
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
  String get subscriptionEntitlements => 'Что входит';

  @override
  String get entitlementProfilesMax => 'Профили';

  @override
  String get entitlementConnectionsMax => 'Подключения';

  @override
  String get entitlementConnectorsBusiness => 'Бизнес-подключения';

  @override
  String get entitlementHistoryMonths => 'История, месяцев';

  @override
  String get entitlementSyncMinInterval => 'Синхронизация не чаще чем';

  @override
  String get entitlementExports => 'Форматы выгрузки';

  @override
  String get entitlementAiAnalyses => 'AI-анализы в месяц';

  @override
  String get entitlementInvestmentsRebalance => 'Ребалансировка портфеля';

  @override
  String get entitlementUnlimited => 'Без ограничений';

  @override
  String get entitlementYes => 'Да';

  @override
  String get entitlementNo => 'Нет';

  @override
  String entitlementMinutes(int count) {
    return '$count мин';
  }

  @override
  String get planOfferTitle => 'Лимит тарифа исчерпан';

  @override
  String planOfferMessage(String entitlement) {
    return '«$entitlement» на вашем тарифе исчерпан. Больше дают тарифы ниже.';
  }

  @override
  String get planOfferMessageUnknown => 'Это действие не входит в ваш тариф.';

  @override
  String get planOfferSeePlans => 'Мой тариф';

  @override
  String get commonCreate => 'Создать';

  @override
  String get commonRename => 'Переименовать';

  @override
  String get commonArchive => 'В архив';

  @override
  String get commonUnarchive => 'Вернуть из архива';

  @override
  String get commonArchived => 'В архиве';

  @override
  String get commonName => 'Название';

  @override
  String get commonNameRequired => 'Укажите название';

  @override
  String commonActions(String name) {
    return 'Действия: $name';
  }

  @override
  String get commonConflict =>
      'Данные изменены в другом месте. Показана новая версия — повторите действие.';

  @override
  String get commonPlanLimit => 'Лимит вашего тарифа исчерпан';

  @override
  String get profilesEmpty => 'Профилей пока нет';

  @override
  String get profilesSelectHint => 'Выберите профиль в списке';

  @override
  String get profileCreate => 'Новый профиль';

  @override
  String get profileTemplate => 'Шаблон';

  @override
  String get templatePersonal => 'Личный';

  @override
  String get templateFop => 'ФЛП';

  @override
  String get templateTov => 'ООО';

  @override
  String get templateInvestment => 'Инвестиции';

  @override
  String profileSummary(String template, String currency) {
    return '$template · $currency';
  }

  @override
  String profileDeleteConfirm(String name) {
    return 'Удалить профиль «$name» со всеми счетами, операциями и режимами? Это действие нельзя отменить.';
  }

  @override
  String get regimesTitle => 'Налоговый режим';

  @override
  String get regimesEmpty => 'Режим ещё не задан';

  @override
  String get regimeChange => 'Сменить режим с даты';

  @override
  String get regimeField => 'Режим';

  @override
  String get regimeVatPayer => 'Плательщик НДС';

  @override
  String get regimeFrom => 'Действует с (ГГГГ-ММ-ДД)';

  @override
  String get regimePickDate => 'Выбрать дату';

  @override
  String get regimeDateInvalid => 'Дата в формате ГГГГ-ММ-ДД';

  @override
  String regimeInterval(String from, String to) {
    return '$from — $to';
  }

  @override
  String regimeOpen(String from) {
    return 'с $from';
  }

  @override
  String get regimeVatYes => 'плательщик НДС';

  @override
  String get regimeVatNo => 'без НДС';

  @override
  String get regimeFopG1 => 'ФЛП, 1 группа';

  @override
  String get regimeFopG2 => 'ФЛП, 2 группа';

  @override
  String get regimeFopG3 => 'ФЛП, 3 группа';

  @override
  String get regimeFopG4 => 'ФЛП, 4 группа';

  @override
  String get regimeFopGeneral => 'ФЛП, общая система';

  @override
  String get regimeTovG3 => 'ООО, 3 группа';

  @override
  String get regimeTovGeneral => 'ООО, общая система';

  @override
  String get accountsTitle => 'Счета';

  @override
  String get accountsEmpty => 'Счетов пока нет';

  @override
  String get moneyAccountCreate => 'Новый счёт';

  @override
  String get moneyAccountKind => 'Тип';

  @override
  String get kindBank => 'Банковский счёт';

  @override
  String get kindCard => 'Карта';

  @override
  String get kindCash => 'Наличные';

  @override
  String get kindBrokerCash => 'Брокерский счёт';

  @override
  String get kindWallet => 'Кошелёк';

  @override
  String get moneyAccountCurrency => 'Валюта';

  @override
  String get moneyAccountCurrencyInvalid =>
      'Код валюты: 2–16 заглавных латинских букв или цифр';

  @override
  String get moneyAccountOpening => 'Начальный остаток (необязательно)';

  @override
  String get moneyAccountOpeningInvalid => 'Число, например 1250.50';

  @override
  String moneyAccountDeleteConfirm(String name) {
    return 'Удалить счёт «$name» со всеми его операциями? Это действие нельзя отменить.';
  }

  @override
  String moneyAccountBalanceLabel(String balance) {
    return 'Остаток: $balance';
  }

  @override
  String get moneyAccountMoreCurrencies => 'Другие валюты счёта';

  @override
  String get moneyAccountCurrencies => 'Валюты';

  @override
  String moneyAccountPrimaryCurrency(String currency) {
    return 'Основная валюта $currency остаётся всегда';
  }

  @override
  String get moneyAccountCommodityInUse =>
      'Эту валюту нельзя убрать: на счёте есть операции в ней.';

  @override
  String get moneyAccountExchange => 'Обмен валют';

  @override
  String get exchangeFromCurrency => 'Отдаю';

  @override
  String get exchangeFromAmount => 'Сумма списания';

  @override
  String get exchangeToCurrency => 'Получаю';

  @override
  String get exchangeToAmount => 'Сумма зачисления';

  @override
  String get exchangeSameCurrency => 'Выберите две разные валюты';

  @override
  String get operationsFilterNone => 'Все операции · Фильтры';

  @override
  String operationsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фильтра',
      many: '$count фильтров',
      few: '$count фильтра',
      one: '$count фильтр',
    );
    return '$_temp0';
  }

  @override
  String get operationsFilters => 'Фильтры';

  @override
  String get operationsFilterAny => 'Все';

  @override
  String get operationsFilterDates => 'Даты';

  @override
  String operationsFilterInterval(String from, String to) {
    return '$from — $to';
  }

  @override
  String get operationsFilterClearDates => 'Убрать даты';

  @override
  String get operationsFilterReset => 'Сбросить';

  @override
  String get operationsFilterApply => 'Применить';

  @override
  String get operationsSelectHint => 'Выберите операцию';

  @override
  String get operationsEmpty => 'Операций нет';

  @override
  String get operationCreate => 'Новая операция';

  @override
  String get operationEdit => 'Изменить';

  @override
  String get operationTitle => 'Операция';

  @override
  String get operationPending => 'Ожидает';

  @override
  String get operationNoValue => '—';

  @override
  String operationAmountLabel(String amount) {
    return 'Сумма: $amount';
  }

  @override
  String get operationAccount => 'Счёт';

  @override
  String get operationAccountRequired => 'Выберите счёт';

  @override
  String get operationCategory => 'Категория';

  @override
  String get operationCategoryAuto => 'По правилам';

  @override
  String get operationCounterparty => 'Контрагент';

  @override
  String get operationDescription => 'Описание';

  @override
  String get operationNote => 'Заметка';

  @override
  String get operationSource => 'Источник';

  @override
  String get operationSourceManual => 'Ручной ввод';

  @override
  String get operationKind => 'Вид';

  @override
  String get operationAmount => 'Сумма';

  @override
  String get operationAmountInvalid => 'Положительное число, например 120.50';

  @override
  String get operationDate => 'Дата (ГГГГ-ММ-ДД)';

  @override
  String get operationDeleteConfirm => 'Удалить операцию? Это нельзя отменить.';

  @override
  String get operationReadOnlyHint =>
      'Сумму операции из подключения изменить нельзя; доступны категория и заметка.';

  @override
  String get operationKindIncome => 'Доход';

  @override
  String get operationKindExpense => 'Расход';

  @override
  String get operationKindTransfer => 'Перевод';

  @override
  String get operationKindTrade => 'Сделка';

  @override
  String get operationKindFee => 'Комиссия';

  @override
  String get operationKindAdjustment => 'Корректировка';

  @override
  String get categorySourceUser => 'выбрано вручную';

  @override
  String get categorySourceRule => 'по правилу';

  @override
  String get categorySourceConnector => 'по коду MCC';

  @override
  String get categorySourceDefault => 'не разобрано';

  @override
  String get categorySourceNone => 'без категории';

  @override
  String categoriesOfProfile(String name) {
    return 'Категории: $name';
  }

  @override
  String rulesOfProfile(String name) {
    return 'Правила: $name';
  }

  @override
  String get categoriesEmpty => 'Категорий нет';

  @override
  String get categorySystem => 'системная';

  @override
  String get categoryCreate => 'Новая категория';

  @override
  String categoryCreateIn(String name) {
    return 'Новая категория в «$name»';
  }

  @override
  String get categoryAddChild => 'Добавить подкатегорию';

  @override
  String categoryDeleteConfirm(String name) {
    return 'Удалить категорию «$name»? Её операции перейдут в родительскую, её правила будут удалены.';
  }

  @override
  String get rulesEmpty => 'Правил нет';

  @override
  String get ruleCreate => 'Новое правило';

  @override
  String get ruleEdit => 'Изменить правило';

  @override
  String get ruleApply => 'Применить к прошлым';

  @override
  String ruleApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменено $count операции',
      many: 'Изменено $count операций',
      few: 'Изменены $count операции',
      one: 'Изменена $count операция',
    );
    return '$_temp0';
  }

  @override
  String get ruleDeleteConfirm =>
      'Удалить правило? Уже назначенные категории останутся.';

  @override
  String get ruleCategory => 'Категория назначения';

  @override
  String get ruleCategoryRequired => 'Выберите категорию';

  @override
  String get ruleCounterparty => 'Контрагент';

  @override
  String get ruleMcc => 'MCC';

  @override
  String get ruleMccInvalid => 'Четыре цифры';

  @override
  String get ruleDescription => 'Описание содержит';

  @override
  String get ruleMatchRequired => 'Укажите хотя бы одно условие';

  @override
  String get rulePriority => 'Приоритет';

  @override
  String get rulePriorityHint => 'Меньшее число проверяется раньше';

  @override
  String get rulePriorityInvalid => 'Целое число';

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
    return 'описание содержит «$value»';
  }

  @override
  String ruleAccountIs(String value) {
    return 'счёт «$value»';
  }

  @override
  String rulePriorityIs(int value) {
    return 'приоритет $value';
  }

  @override
  String get overviewCapital => 'Капитал';

  @override
  String overviewCapitalLabel(String amount) {
    return 'Капитал: $amount';
  }

  @override
  String overviewRatesDate(String date) {
    return 'По курсам НБУ на $date';
  }

  @override
  String get overviewRatesUnavailable =>
      'Курсы сейчас недоступны, поэтому общая сумма не посчитана. Ниже — остатки счетов в их валютах.';

  @override
  String get overviewRecent => 'Последние операции';

  @override
  String get overviewAllOperations => 'Все';

  @override
  String get moreTransfers => 'Переводы';

  @override
  String get linksSuggestedOnly => 'Только предложения';

  @override
  String get linksEmpty => 'Переводов нет.';

  @override
  String get linksNone => 'Не связана с другими операциями.';

  @override
  String get linkKindProfitWithdrawal => 'Вывод прибыли';

  @override
  String get linkKindDividends => 'Дивиденды';

  @override
  String get linkKindSalary => 'Зарплата';

  @override
  String get linkKindOther => 'Другое';

  @override
  String get linkStatusSuggested => 'Предложение';

  @override
  String get linkStatusAuto => 'Связано автоматически';

  @override
  String get linkStatusConfirmed => 'Подтверждено';

  @override
  String get linkStatusRejected => 'Отклонено';

  @override
  String get linkStatusBroken => 'Разорвано';

  @override
  String get linkTypeTransfer => 'Перевод между счетами';

  @override
  String get linkTypeInterProfile => 'Между профилями';

  @override
  String get linkConfirm => 'Подтвердить';

  @override
  String get linkReject => 'Отклонить';

  @override
  String get linkBreak => 'Разорвать';

  @override
  String get linkBreakConfirm =>
      'Разорвать связь? Операции вернутся в свои категории.';

  @override
  String get linkActions => 'Действия';

  @override
  String get linkCreateTitle => 'Перевод между профилями';

  @override
  String get linkCreate => 'Связать с другим профилем';

  @override
  String get linkProfile => 'Профиль';

  @override
  String get linkProfileRequired => 'Выберите профиль';

  @override
  String get linkOperation => 'Операция';

  @override
  String get linkOperationRequired => 'Выберите операцию';

  @override
  String get linkKind => 'Вид';

  @override
  String get linkKindRequired => 'Выберите вид';

  @override
  String get reconciliationScopeAll => 'Все счета';

  @override
  String get reconciliationScopeInTransit => 'В пути';

  @override
  String get reconciliationScopeAcquiring => 'Расчёты с эквайрингом';

  @override
  String get reconciliationScopeInterProfile => 'Расчёты с другими профилями';

  @override
  String get reconciliationEmpty => 'Всё сверено.';

  @override
  String reconciliationAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
      zero: 'Сегодня',
    );
    return '$_temp0';
  }

  @override
  String get importTitle => 'Импорт выписки';

  @override
  String get importExpired => 'Предпросмотр устарел. Загрузите файл ещё раз.';

  @override
  String get importNoAccounts =>
      'Импорт возможен только на ручной счёт. Создайте его в «Профилях».';

  @override
  String get importFormat => 'Формат';

  @override
  String get importFormatCsv => 'CSV';

  @override
  String get importFormatPrivat24 => 'Выписка Приват24 (XLSX)';

  @override
  String get importPick => 'Выбрать файл';

  @override
  String get importNoFile => 'Файл не выбран';

  @override
  String get importUpload => 'Прочитать';

  @override
  String importCounts(int newCount, int duplicate, int invalid) {
    return 'Новых: $newCount · дубликатов: $duplicate · с ошибками: $invalid';
  }

  @override
  String get importRows => 'Строки';

  @override
  String importPost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Провести $count операции',
      many: 'Провести $count операций',
      few: 'Провести $count операции',
      one: 'Провести $count операцию',
    );
    return '$_temp0';
  }

  @override
  String get importMapping => 'Столбцы файла';

  @override
  String get importColumnNone => '—';

  @override
  String get importReread => 'Прочитать ещё раз';

  @override
  String get importColumnDate => 'Дата';

  @override
  String get importColumnAmount => 'Сумма';

  @override
  String get importColumnDebit => 'Расход';

  @override
  String get importColumnCredit => 'Поступление';

  @override
  String get importColumnCurrency => 'Валюта';

  @override
  String get importColumnDescription => 'Описание';

  @override
  String get importColumnCounterparty => 'Контрагент';

  @override
  String get importColumnExternalId => 'Идентификатор банка';

  @override
  String get importStatusNew => 'Новая';

  @override
  String get importStatusDuplicate => 'Дубликат';

  @override
  String get importStatusInvalid => 'Ошибка';

  @override
  String get importReasonDateMissing => 'нет даты';

  @override
  String get importReasonDateInvalid => 'дата не читается';

  @override
  String get importReasonAmountMissing => 'нет суммы';

  @override
  String get importReasonAmountInvalid => 'сумма не читается';

  @override
  String get importReasonAmountZero => 'нулевая сумма';

  @override
  String get importReasonDebitAndCredit => 'заполнены и расход, и поступление';

  @override
  String get importReasonCurrencyInvalid => 'неизвестная валюта';

  @override
  String get importReasonCurrencyMismatch => 'валюта не совпадает со счётом';

  @override
  String get importReasonCurrencyMissing => 'не указана валюта строки';

  @override
  String get importCurrency => 'Валюта строк';

  @override
  String get importCurrencyFromFile => 'Из столбца «Валюта» файла';

  @override
  String get importReasonScaleExceeded => 'слишком много знаков после запятой';

  @override
  String get importReasonMappingIncomplete =>
      'не указаны столбцы даты или суммы';

  @override
  String get importReasonAlreadyImported => 'уже есть на счёте';

  @override
  String get importReasonRepeatedInFile => 'повторяется в файле';

  @override
  String importLine(int line) {
    return 'строка $line';
  }

  @override
  String importPosted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Проведено $count операции',
      many: 'Проведено $count операций',
      few: 'Проведено $count операции',
      one: 'Проведена $count операция',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(int duplicate, int invalid) {
    return 'Пропущено дубликатов: $duplicate, с ошибками: $invalid';
  }

  @override
  String get importToOperations => 'К операциям';

  @override
  String get connectionsAdd => 'Подключить банк';

  @override
  String get connectionsEmpty => 'Подключений пока нет.';

  @override
  String get connectionsSelectHint => 'Выберите подключение слева.';

  @override
  String get connectionsCatalogTitle => 'Выберите провайдера';

  @override
  String get connectionsCatalogEmpty =>
      'Сервер пока не предлагает провайдеров.';

  @override
  String connectTitle(String name) {
    return 'Подключение: $name';
  }

  @override
  String get connectToken => 'Токен';

  @override
  String get connectRequestId => 'Идентификатор запроса';

  @override
  String get connectAddress => 'Публичный адрес';

  @override
  String get connectFieldRequired => 'Заполните поле';

  @override
  String get connectHintToken =>
      'Создайте токен доступа в кабинете провайдера и вставьте его сюда. Он хранится только зашифрованным на сервере.';

  @override
  String get connectHintTokenRequestId =>
      'Вставьте токен и идентификатор запроса из кабинета провайдера. Они хранятся только зашифрованными на сервере.';

  @override
  String get connectHintAddress =>
      'Вставьте публичный адрес кошелька: он позволяет только читать данные.';

  @override
  String get connectKindUnsupported =>
      'Эта версия приложения не умеет подключать такого провайдера. Обновите приложение.';

  @override
  String get connectSubmit => 'Подключить';

  @override
  String get connectionMark => 'подключено';

  @override
  String get assignTitle => 'Счета подключения';

  @override
  String get assignHint =>
      'Выберите для каждого счёта профиль или не добавляйте его.';

  @override
  String get assignIgnore => 'Не добавлять';

  @override
  String assignProfileFor(String name) {
    return 'Профиль для «$name»';
  }

  @override
  String get assignNone => 'Провайдер не нашёл счетов.';

  @override
  String get assignEdit => 'Счета';

  @override
  String get connectionStatusActive => 'Работает';

  @override
  String get connectionStatusActiveHint => 'Операции поступают автоматически.';

  @override
  String get connectionStatusNeedsReauth => 'Нужен повторный вход';

  @override
  String get connectionStatusNeedsReauthHint =>
      'Провайдер отклонил данные входа. Синхронизация остановлена, пока вы не подключитесь снова.';

  @override
  String get connectionStatusRateLimited => 'Провайдер просит подождать';

  @override
  String get connectionStatusRateLimitedHint =>
      'Следующая синхронизация начнётся, как только провайдер позволит.';

  @override
  String get connectionStatusError => 'Ошибка синхронизации';

  @override
  String get connectionStatusErrorHint =>
      'Последняя синхронизация не удалась. Попробуйте синхронизировать ещё раз.';

  @override
  String get connectionStatusDisabled => 'Отключено';

  @override
  String get connectionStatusDisabledHint =>
      'Подключение отключено, операции не поступают.';

  @override
  String get connectionStatusUnknownHint =>
      'Это состояние незнакомо этой версии приложения.';

  @override
  String get connectionReauth => 'Ввести данные снова';

  @override
  String get connectionSync => 'Синхронизировать';

  @override
  String connectionLastSync(String when) {
    return 'Последняя синхронизация: $when';
  }

  @override
  String connectionNextSync(String when) {
    return 'Следующая синхронизация: $when';
  }

  @override
  String get connectionNeverSynced => 'Ещё не синхронизировано';

  @override
  String get syncQueued => 'Синхронизация в очереди…';

  @override
  String get syncRunning => 'Синхронизация идёт…';

  @override
  String syncSucceeded(int posted, int duplicates) {
    return 'Синхронизировано. Новых операций: $posted, уже были: $duplicates';
  }

  @override
  String syncFailed(String code) {
    return 'Синхронизация не удалась ($code)';
  }

  @override
  String connectionDeleteTitle(String name) {
    return 'Удалить подключение «$name»?';
  }

  @override
  String get connectionDeleteQuestion =>
      'Что сделать с загруженными операциями?';

  @override
  String get connectionDeleteKeep => 'Оставить как архив';

  @override
  String get connectionDeleteKeepHint =>
      'Счета и операции останутся в архиве только для чтения.';

  @override
  String get connectionDeleteAll => 'Удалить вместе';

  @override
  String get connectionDeleteAllHint =>
      'Счета подключения и все их операции будут удалены.';

  @override
  String syncProgress(int fetched, int posted) {
    return 'Синхронизация… Получено операций: $fetched, новых: $posted';
  }

  @override
  String get reauthMismatchHint =>
      'Эти данные принадлежат другому клиенту банка, поэтому к этому подключению их не добавить. Их можно подключить как новое подключение.';

  @override
  String get reauthConnectNew => 'Новое подключение';

  @override
  String get connectHintPrivat24 =>
      'В Приват24 для бизнеса откройте «Інтеграція (Автоклієнт)» → «Підключити API». В «Обмеження по сервісам» оставьте только «Отримання балансів і транзакцій за рахунками», тогда токен позволяет только читать. Вставьте токен сюда: он хранится только зашифрованным на сервере.';

  @override
  String get connectHintMonobankQr =>
      'Создайте токен в личном кабинете monobank для бизнеса (web.monobank.ua) и вставьте его сюда. Fynona только читает платежи эквайринга; токен хранится только зашифрованным на сервере.';

  @override
  String get connectHintLicensePin =>
      'Укажите ключ лицензии кассы и PIN-код кассира из кабинета Checkbox или логин и пароль кассира. Fynona только читает чеки; данные хранятся только зашифрованными на сервере.';

  @override
  String get connectByLicense => 'Ключ и PIN';

  @override
  String get connectByLogin => 'Логин и пароль';

  @override
  String get connectLicenseKey => 'Ключ лицензии кассы';

  @override
  String get connectPinCode => 'PIN-код кассира';

  @override
  String get connectLogin => 'Логин кассира';

  @override
  String get connectPassword => 'Пароль кассира';

  @override
  String get connectTestMode => 'Тестовая касса';

  @override
  String get connectTestModeHint =>
      'Только для тестовой среды провайдера: тогда загружаются и тестовые чеки.';

  @override
  String get acquiringTitle => 'Эквайринг';

  @override
  String get acquiringGross => 'Сумма платежа';

  @override
  String get acquiringFee => 'Комиссия';

  @override
  String get acquiringNet => 'К выплате';

  @override
  String get acquiringRrn => 'RRN';

  @override
  String get acquiringApprovalCode => 'Код авторизации';

  @override
  String get acquiringQrDesk => 'Касса QR';

  @override
  String get acquiringSettlement => 'Выплата';

  @override
  String get acquiringSettlementOpen => 'Открыть операцию выплаты';

  @override
  String get acquiringUnsettled => 'Ещё не выплачено';

  @override
  String get linkTypeAcquiring => 'Выплата эквайринга';

  @override
  String get linkLegOpen => 'Открыть операцию';

  @override
  String get receiptTitle => 'Чек';

  @override
  String get receiptTotal => 'Сумма чека';

  @override
  String get receiptFiscalCode => 'Фискальный номер';

  @override
  String get receiptPayments => 'Оплата';

  @override
  String get receiptMethodCash => 'Наличные';

  @override
  String get receiptMethodCard => 'Карта';

  @override
  String get receiptTypeSell => 'Продажа';

  @override
  String get receiptTypeReturn => 'Возврат';

  @override
  String get receiptTypeServiceIn => 'Служебное внесение';

  @override
  String get receiptTypeServiceOut => 'Служебная выдача';

  @override
  String get reconciliationScopeReceipts => 'Чеки без платежа';

  @override
  String get reconciliationReceiptsEmpty =>
      'Все чеки с картой нашли свои платежи.';

  @override
  String get investmentsEmpty =>
      'Счетов хранения пока нет. Добавьте брокерский счёт или кошелёк в инвестиционном профиле.';

  @override
  String get investmentsSelectHint => 'Выберите счёт, чтобы увидеть позиции';

  @override
  String get investmentsConnected =>
      'Подключённый счёт: операции приходят из источника, вручную их не добавить.';

  @override
  String get investmentsAddOperation => 'Добавить операцию';

  @override
  String get investmentsHoldings => 'Позиции';

  @override
  String get investmentsHoldingsEmpty => 'Позиций пока нет.';

  @override
  String investmentsQuantity(String quantity) {
    return 'Количество: $quantity';
  }

  @override
  String investmentsPrice(String price, String source, String date) {
    return 'Цена: $price · $source, $date';
  }

  @override
  String get investmentsUnpriced => 'Без цены';

  @override
  String investmentsValue(String value) {
    return 'Стоимость: $value';
  }

  @override
  String investmentsCostBasis(String cost) {
    return 'Себестоимость: $cost';
  }

  @override
  String investmentsPnl(String pnl) {
    return 'Нереализованный результат: $pnl';
  }

  @override
  String get investmentsLots => 'Лоты (FIFO)';

  @override
  String get investmentsLotsEmpty => 'Открытых лотов нет.';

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
  String get investmentsSales => 'Продажи';

  @override
  String investmentsSale(String date, String quantity, String proceeds) {
    return '$date · $quantity · выручка $proceeds';
  }

  @override
  String investmentsRealized(String pnl) {
    return 'Реализованный результат: $pnl';
  }

  @override
  String investmentsOversold(String quantity) {
    return 'Продано больше, чем было в лотах: $quantity';
  }

  @override
  String get investmentsPrices => 'История цен';

  @override
  String get investmentsPricesEmpty => 'Цен пока нет.';

  @override
  String investmentsPriceRow(String date, String price, String source) {
    return '$date · $price · $source';
  }

  @override
  String get investmentsAddPrice => 'Добавить цену';

  @override
  String get investmentsProviderPriced =>
      'Цену этого инструмента даёт источник.';

  @override
  String get priceSourceManual => 'вручную';

  @override
  String get priceSourceNbu => 'НБУ';

  @override
  String get priceSourceGlobal => 'настройки';

  @override
  String get priceSourceIdentity => 'валюта';

  @override
  String get instrumentClassStock => 'Акции';

  @override
  String get instrumentClassBond => 'Облигации';

  @override
  String get instrumentClassEtf => 'ETF';

  @override
  String get instrumentClassFund => 'Фонды';

  @override
  String get instrumentClassMetal => 'Металлы';

  @override
  String get instrumentClassCrypto => 'Криптовалюта';

  @override
  String get instrumentClassOther => 'Другое';

  @override
  String get assetsMoney => 'Деньги';

  @override
  String get investmentTypeBuy => 'Покупка';

  @override
  String get investmentTypeSell => 'Продажа';

  @override
  String get investmentTypeDividend => 'Дивиденды';

  @override
  String get investmentTypeSplit => 'Сплит';

  @override
  String get investmentType => 'Тип';

  @override
  String get investmentInstrument => 'Инструмент';

  @override
  String get investmentInstrumentRequired => 'Выберите инструмент';

  @override
  String get investmentQuantity => 'Количество';

  @override
  String get investmentSplitQuantity => 'Изменение количества (со знаком)';

  @override
  String get investmentSplitInvalid => 'Число со знаком, напр. 10 или -5';

  @override
  String get investmentAmount => 'Сумма';

  @override
  String get investmentCommission => 'Комиссия (необязательно)';

  @override
  String get investmentWithheld => 'Удержанный налог (необязательно)';

  @override
  String get instrumentCreate => 'Новый инструмент';

  @override
  String get instrumentClass => 'Класс';

  @override
  String get instrumentName => 'Название';

  @override
  String get instrumentScale => 'Знаков после запятой (0–18)';

  @override
  String get instrumentScaleInvalid => 'Целое число от 0 до 18';

  @override
  String get instrumentIdentifier => 'Идентификатор';

  @override
  String get instrumentByIsin => 'ISIN';

  @override
  String get instrumentByTicker => 'Тикер и биржа';

  @override
  String get instrumentByToken => 'Токен в сети';

  @override
  String get instrumentTicker => 'Тикер';

  @override
  String get instrumentExchange => 'Биржа (необязательно)';

  @override
  String get instrumentNetwork => 'Сеть, напр. ethereum';

  @override
  String get instrumentContract => 'Контракт (пусто для нативной монеты)';

  @override
  String get instrumentFieldRequired => 'Обязательное поле';

  @override
  String get instrumentDuplicate => 'Такой инструмент уже есть';

  @override
  String get priceCreateTitle => 'Цена инструмента';

  @override
  String get priceAmount => 'Цена за единицу';

  @override
  String overviewHoldingsPart(String amount) {
    return 'Из них инвестиции: $amount';
  }

  @override
  String overviewUnpriced(int count) {
    return 'Инструментов без цены, не учтено: $count';
  }

  @override
  String get overviewStructure => 'Структура активов';

  @override
  String overviewStructureLabel(String name, String amount, int percent) {
    return '$name: $amount, $percent процентов';
  }

  @override
  String overviewShare(int percent) {
    return '$percent %';
  }

  @override
  String get connectHintIbkr =>
      'Fynona читает отчёты Interactive Brokers через Flex Web Service: только чтение, без доступа к торговле. Настройте его в Client Portal:';

  @override
  String get ibkrStepToken =>
      'Performance & Reports → Flex Queries → Flex Web Service Configuration: включите сервис и создайте токен. Срок действия — от 6 часов до 1 года; когда он истечёт, подключение попросит новый токен. Ограничение по IP оставьте пустым: токен использует сервер Fynona, а не ваше устройство. Новый токен отменяет предыдущий.';

  @override
  String get ibkrStepQuery =>
      'Flex Queries → Activity Flex Query → «+»: включите разделы Account Information, Cash Report, Cash Transactions, Corporate Actions, Open Positions, Financial Instrument Information и Trades, в каждом — все поля. Выберите для Trades — Execution; для Cash Transactions и Corporate Actions — Detail; для Open Positions — Summary.';

  @override
  String get ibkrStepFormat =>
      'Delivery Configuration: формат XML, период Last 365 Calendar Days, формат даты yyyyMMdd или yyyy-MM-dd. Сохраните запрос.';

  @override
  String get ibkrStepPaste =>
      'Скопируйте Query ID из списка запросов и вставьте его и токен ниже. Они хранятся только зашифрованными на сервере.';

  @override
  String get ibkrToken => 'Flex-токен';

  @override
  String get ibkrQueryId => 'Query ID';

  @override
  String get ibkrErrorToken =>
      'IBKR не принял токен или Query ID: токен недействителен или срок его действия истёк. Создайте новый токен в Flex Web Service Configuration и проверьте Query ID.';

  @override
  String ibkrErrorRateLimit(int minutes) {
    return 'IBKR ограничивает количество запросов этого токена (до 10 в минуту). Попробуйте снова через $minutes мин.';
  }

  @override
  String get ibkrErrorUnavailable =>
      'IBKR не ответил или отклонил запрос. Чаще всего токен ограничен IP-адресом: создайте новый токен без ограничения по IP. Также проверьте, что Query ID — это Activity Flex Query этого счёта. Иначе попробуйте позже.';

  @override
  String get connectHintWallet =>
      'Вставьте публичный адрес кошелька: он позволяет только читать баланс. Fynona читает монету сети и популярные токены (USDT и USDC в Ethereum, USDT в Tron). В списках адрес показывается сокращённо.';

  @override
  String get walletNetwork => 'Сеть';

  @override
  String get networkBitcoin => 'Bitcoin';

  @override
  String get networkEthereum => 'Ethereum';

  @override
  String get networkTron => 'Tron';

  @override
  String walletAddressInvalid(String network) {
    return 'Это не адрес сети $network. Проверьте, что он скопирован полностью.';
  }

  @override
  String get investmentsConnect => 'Подключить IBKR или кошелёк';

  @override
  String get investmentsConnectHint =>
      'Чтобы подключить IBKR или кошелёк, выберите инвестиционный профиль или создайте его.';

  @override
  String get reconTitle => 'Сверка с источником';

  @override
  String reconRow(String book, String reported) {
    return 'Учёт: $book · Источник: $reported';
  }

  @override
  String reconReportedAt(String date) {
    return 'Данные источника на $date';
  }

  @override
  String reconDifference(String difference) {
    return 'Разница: $difference';
  }

  @override
  String get reconMatch => 'Совпадает';

  @override
  String get reconMismatchHint =>
      'Количество в учёте не совпадает с данными источника: часть операций не загружена или загружена дважды. Синхронизируйте подключение; для IBKR проверьте, что Flex Query охватывает все сделки, для кошелька — что ручные операции не дублируют синхронизированные.';

  @override
  String get reconNoReport =>
      'Источник ещё не сообщил количество: синхронизируйте подключение.';

  @override
  String get discoveredTitle => 'Найдено';

  @override
  String get discoveredHint =>
      'Токены, которые синхронизация нашла на кошельке. Отслеживайте токен, чтобы он вошёл в капитал, или игнорируйте его.';

  @override
  String get discoveredEmpty => 'Новых токенов не найдено.';

  @override
  String discoveredBalance(String quantity) {
    return 'Баланс: $quantity';
  }

  @override
  String get discoveredTrack => 'Отслеживать';

  @override
  String get discoveredIgnore => 'Игнорировать';

  @override
  String get discoveredRestore => 'Вернуть';

  @override
  String discoveredTrackLabel(String symbol) {
    return 'Отслеживать $symbol';
  }

  @override
  String discoveredIgnoreLabel(String symbol) {
    return 'Игнорировать $symbol';
  }

  @override
  String discoveredRestoreLabel(String symbol) {
    return 'Вернуть $symbol';
  }

  @override
  String discoveredIgnored(int count) {
    return 'Игнорируемые: $count';
  }

  @override
  String discoveredWaiting(int count) {
    return 'Найденные токены ждут решения: $count';
  }

  @override
  String get investmentsEstimated => 'оценочная';

  @override
  String get investmentsEstimatedHint =>
      'Оценочная себестоимость: прирост баланса кошелька по цене на момент снимка, а не цена покупки.';

  @override
  String get portfolioTitle => 'Портфель';

  @override
  String portfolioOf(String name) {
    return 'Портфель «$name»';
  }

  @override
  String get portfolioSubtitle => 'Целевое распределение и ребалансировка';

  @override
  String get portfolioAllocation => 'Распределение: сейчас и цель';

  @override
  String portfolioTotal(String amount, String date) {
    return 'Оценено инструментов: $amount на $date';
  }

  @override
  String get portfolioAllocationEmpty => 'Оценённых инструментов пока нет.';

  @override
  String portfolioCash(String amount) {
    return 'Деньги вне распределения: $amount';
  }

  @override
  String get portfolioUnpriced => 'Не учтено';

  @override
  String portfolioUnpricedRow(String name, String quantity, String reason) {
    return '$name: $quantity — $reason';
  }

  @override
  String get portfolioNoPrice => 'нет цены';

  @override
  String get portfolioNoRate => 'нет курса валюты цены';

  @override
  String portfolioRowLabel(
    String name,
    String value,
    String current,
    String target,
  ) {
    return '$name: $value, сейчас $current процентов, цель $target процентов';
  }

  @override
  String portfolioRowLabelNoTarget(String name, String value, String current) {
    return '$name: $value, сейчас $current процентов, без цели';
  }

  @override
  String portfolioCurrent(String percent) {
    return 'Сейчас: $percent %';
  }

  @override
  String portfolioTarget(String percent) {
    return 'Цель: $percent %';
  }

  @override
  String get portfolioNoTarget => 'Без цели';

  @override
  String get portfolioTargets => 'Целевое распределение';

  @override
  String get portfolioTargetsEmpty => 'Целей пока нет.';

  @override
  String portfolioPercent(String percent) {
    return '$percent %';
  }

  @override
  String get portfolioEditTargets => 'Изменить цели';

  @override
  String get portfolioBasis => 'Цели по';

  @override
  String get portfolioBasisClass => 'классам инструментов';

  @override
  String get portfolioBasisInstrument => 'инструментам';

  @override
  String get portfolioNoInstruments => 'В портфеле пока нет инструментов.';

  @override
  String get portfolioWeightInvalid =>
      'Процент больше 0 и до 100, не более 4 знаков после запятой';

  @override
  String portfolioSum(String sum) {
    return 'Итого: $sum %';
  }

  @override
  String get portfolioSumNeeded => 'должно быть ровно 100 %';

  @override
  String get calculatorTitle => 'Калькулятор ребалансировки';

  @override
  String get calculatorNote =>
      'Это только расчёт: ничего не покупается и не продаётся, налоги не учтены.';

  @override
  String get calculatorNeedsTargets => 'Сначала задайте цели.';

  @override
  String get calculatorMode => 'Режим';

  @override
  String get calculatorRebalance => 'Ребалансировка';

  @override
  String get calculatorDeposit => 'Пополнение';

  @override
  String get calculatorWithdraw => 'Вывод';

  @override
  String get calculatorAmount => 'Сумма';

  @override
  String get calculatorRun => 'Рассчитать';

  @override
  String get calculatorUpgrade =>
      'Калькулятор не входит в ваш тариф. Цели можно задавать на любом тарифе.';

  @override
  String calculatorTrades(String mode) {
    return 'Предлагаемые сделки: $mode';
  }

  @override
  String get calculatorBalanced => 'Портфель уже соответствует целям.';

  @override
  String calculatorBuy(String quantity, String name, String amount) {
    return 'Купить $quantity $name на $amount';
  }

  @override
  String calculatorSell(String quantity, String name, String amount) {
    return 'Продать $quantity $name на $amount';
  }

  @override
  String calculatorPrice(String price) {
    return 'Цена: $price';
  }

  @override
  String calculatorTotals(String before, String after) {
    return 'Стоимость: $before → $after';
  }

  @override
  String calculatorCashLeft(String amount) {
    return 'Остаток денег: $amount';
  }

  @override
  String calculatorUnreachable(String name) {
    return 'Цель «$name» недостижима: нет инструмента с ценой';
  }

  @override
  String get portfolioPercentSign => '%';

  @override
  String moneyAccountProvisional(String amount) {
    return 'Предварительные сделки: $amount — их подтвердит следующая ежедневная выписка, в разницу с банком они не входят';
  }

  @override
  String reconProvisional(String quantity) {
    return 'Из них предварительные: $quantity — сделки за сегодня, источник их ещё не отчитал, поэтому в сверку они не входят';
  }

  @override
  String investmentsProvisionalQuantity(String quantity) {
    return 'Предварительная: $quantity — сделки за сегодня, их подтвердит следующая ежедневная выписка';
  }

  @override
  String get investmentsProvisional => 'предварительная';

  @override
  String get investmentsProvisionalHint =>
      'Предварительная сделка: IBKR подтвердил исполнение, но ежедневная выписка её ещё не содержит. Следующая выписка подтвердит сделку, исправит её суммы или отменит.';

  @override
  String get ibkrStepConfirms =>
      'Необязательно, для сделок за сегодня: Flex Queries → Trade Confirmation Flex Query → «+»: включите раздел Trade Confirmations с полями Account ID, Trade ID, Execution ID, Symbol, Asset Category, Currency, Buy/Sell, Quantity, Price, Commission, Date/Time и Trade Date (или все поля); формат XML, период Today. Сохраните запрос и вставьте его Query ID в поле «Query ID подтверждений сделок». Тогда сделки будут появляться через несколько минут как предварительные, а ежедневная выписка их подтвердит.';

  @override
  String get ibkrConfirmQueryId => 'Query ID подтверждений сделок';

  @override
  String get ibkrConfirmQueryIdOptional =>
      'Query ID подтверждений сделок (необязательно)';

  @override
  String get ibkrConfirmQueryIdKeep =>
      'Пустое поле оставляет сохранённый Query ID подтверждений без изменений.';

  @override
  String get ibkrConfirmQueryIdDigits => 'Query ID состоит только из цифр.';

  @override
  String get ibkrConfirmsHint =>
      'Добавьте Trade Confirmation Flex Query, чтобы сделки за сегодня появлялись сразу как предварительные. IBKR проверяет запросы вместе с токеном, поэтому введите токен и Query ID отчёта ещё раз:';

  @override
  String get connectionAddConfirms => 'Добавить для сделок за сегодня';

  @override
  String get analyticsPrevMonth => 'Предыдущий месяц';

  @override
  String get analyticsNextMonth => 'Следующий месяц';

  @override
  String analyticsPeriodLabel(String period) {
    return 'Период: $period. Выбрать другой';
  }

  @override
  String get analyticsCurrency => 'Валюта отображения';

  @override
  String get analyticsCurrencyDefault => 'Моя валюта';

  @override
  String get analyticsProfileReport => 'Отчёт профиля';

  @override
  String get analyticsCashFlow => 'Денежный поток';

  @override
  String get analyticsCategories => 'Категории';

  @override
  String get analyticsCapitalTrend => 'Динамика капитала';

  @override
  String get analyticsFopTurnover => 'Оборот ФЛП';

  @override
  String get analyticsEmpty => 'За этот период операций нет';

  @override
  String get analyticsCapitalEmpty => 'За этот период данных о капитале нет';

  @override
  String analyticsFlowSummary(String inflow, String outflow, String net) {
    return 'Поступления $inflow · расходы $outflow · разница $net';
  }

  @override
  String analyticsBucketLabel(
    String period,
    String inflow,
    String outflow,
    String net,
  ) {
    return '$period: поступления $inflow, расходы $outflow, разница $net';
  }

  @override
  String analyticsInterProfile(String inflow, String outflow) {
    return 'Между профилями: поступило $inflow, передано $outflow';
  }

  @override
  String analyticsPointLabel(String date, String total) {
    return '$date: капитал $total';
  }

  @override
  String analyticsCapitalLast(String total) {
    return 'На конец периода: $total';
  }

  @override
  String get analyticsExpense => 'Расходы';

  @override
  String get analyticsIncome => 'Поступления';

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
    return '$revenue из $limit';
  }

  @override
  String get analyticsFopOk => 'В пределах лимита';

  @override
  String get analyticsFopWarning => 'Более 80 % лимита';

  @override
  String get analyticsFopExceeded => 'Лимит превышен';

  @override
  String analyticsFopLabel(
    String name,
    String regime,
    String revenue,
    String limit,
    String percent,
    String state,
  ) {
    return '$name, $regime: оборот $revenue из лимита $limit, $percent %. $state';
  }

  @override
  String analyticsFopNotFop(String name) {
    return '$name: это не профиль ФЛП';
  }

  @override
  String analyticsFopNoRegime(String name) {
    return '$name: на эту дату не указана группа налогообложения';
  }

  @override
  String analyticsFopNoLimit(String name) {
    return '$name: для этой группы лимита оборота нет';
  }

  @override
  String analyticsFopNoLimitVersion(String name) {
    return '$name: лимит на этот год ещё не внесён';
  }

  @override
  String analyticsPartialRates(String list) {
    return 'Неполные данные: нет курсов $list';
  }

  @override
  String analyticsPartialPrices(String list) {
    return 'Неполные данные: нет цен $list';
  }

  @override
  String analyticsListMore(String list, String count) {
    return '$list и ещё $count';
  }

  @override
  String operationsTotalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count операции',
      many: '$count операций',
      few: '$count операции',
      one: '$count операция',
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
    return '$currency: поступления $inflow, расходы $outflow, итого $net';
  }

  @override
  String operationsTotalsDisplay(String inflow, String outflow, String net) {
    return 'Всего: поступления $inflow, расходы $outflow, итого $net';
  }

  @override
  String moneyAccountReportedMore(String reported, String difference) {
    return 'Банк: $reported · в банке на $difference больше';
  }

  @override
  String moneyAccountReportedLess(String reported, String difference) {
    return 'Банк: $reported · в банке на $difference меньше';
  }

  @override
  String moneyAccountReportedMatch(String reported) {
    return 'Банк: $reported · совпадает с учётом';
  }

  @override
  String analyticsFopTitle(String name, String regime) {
    return '$name · $regime';
  }

  @override
  String get dashboardWidgets => 'Виджеты';

  @override
  String get dashboardEdit => 'Настроить виджеты';

  @override
  String get dashboardDone => 'Готово';

  @override
  String get dashboardAdd => 'Добавить виджет';

  @override
  String dashboardRemove(String name) {
    return 'Убрать: $name';
  }

  @override
  String dashboardMoveUp(String name) {
    return 'Выше: $name';
  }

  @override
  String dashboardMoveDown(String name) {
    return 'Ниже: $name';
  }

  @override
  String get dashboardConflict =>
      'Виджеты изменены в другом месте. Показана новая версия — повторите изменение.';

  @override
  String get dashboardEmpty =>
      'Виджетов нет. Добавьте их в настройках виджетов.';

  @override
  String get dashboardPortfolio => 'Структура портфеля';

  @override
  String get dashboardUnreconciled => 'Несверенное';

  @override
  String get dashboardConnections => 'Подключения';

  @override
  String get dashboardPeriodMonth => 'этот месяц';

  @override
  String get dashboardPeriodQuarter => '3 месяца';

  @override
  String get dashboardPeriodYear => '12 месяцев';

  @override
  String dashboardTitlePeriod(String title, String period) {
    return '$title · $period';
  }

  @override
  String dashboardUnreconciledCount(String count) {
    return 'Ждут сверки: $count';
  }

  @override
  String get dashboardUnreconciledNone => 'Всё сверено';

  @override
  String get dashboardOpen => 'Открыть';

  @override
  String dashboardConnectionsSummary(String active, String attention) {
    return 'Работают: $active · Требуют внимания: $attention';
  }

  @override
  String get dashboardConnectionsNone => 'Подключений нет';

  @override
  String dashboardWidgetLabel(String title, String summary) {
    return 'Виджет «$title»: $summary';
  }

  @override
  String dashboardCategoriesSummary(String name, String amount) {
    return 'Крупнейшие расходы: $name, $amount';
  }

  @override
  String dashboardRecentSummary(String count) {
    return 'Операций: $count';
  }

  @override
  String get notificationsKinds => 'Что присылать';

  @override
  String get notificationsConnectionAttention => 'Подключение требует внимания';

  @override
  String get notificationsFopLimit => 'Лимит дохода ФОП';

  @override
  String get notificationsLargeInflow => 'Крупное поступление';

  @override
  String get notificationsExportReady => 'Экспорт готов';

  @override
  String get notificationsThreshold => 'Порог крупного поступления';

  @override
  String get notificationsThresholdAmount => 'Сумма';

  @override
  String get notificationsThresholdCurrency => 'Валюта';

  @override
  String get notificationsThresholdHint => 'Пусто — без порога';

  @override
  String get notificationsThresholdInvalid =>
      'Положительное число, не больше двух знаков после точки, например 5000.50';

  @override
  String notificationsThresholdCurrent(String amount) {
    return 'Текущий порог: $amount';
  }

  @override
  String get notificationsConflict =>
      'Настройки изменены в другом месте. Данные обновлены — внесите изменения ещё раз.';

  @override
  String get notificationsPushOff =>
      'Push-уведомления на этом устройстве не разрешены. События всё равно появятся в приложении.';

  @override
  String get notificationsPushAllow => 'Разрешить уведомления';

  @override
  String get notificationsPushUnavailable =>
      'На этом устройстве push-уведомлений нет. События появятся в приложении.';

  @override
  String get inboxEmpty => 'Уведомлений пока нет';

  @override
  String get inboxReadAll => 'Прочитать все';

  @override
  String inboxUnreadItem(String title) {
    return 'Непрочитанное: $title';
  }

  @override
  String inboxUnreadLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочитанного',
      many: '$count непрочитанных',
      few: '$count непрочитанных',
      one: '$count непрочитанное',
    );
    return '$name, $_temp0';
  }

  @override
  String inboxBannerLabel(String title, String body) {
    return 'Новое уведомление: $title\n$body';
  }
}
