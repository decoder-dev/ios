# DecoderSecure Talk iOS

## Что изменено

- Репозиторий: `nextcloud/talk-ios`, именно Talk, а не Nextcloud Files.
- Сервер предустановлен и не редактируется: `https://202.49.176.64.sslip.io`.
- Бренд, цвет, логотип и иконка заменены на DecoderSecure; приложение использует тёмную тему с контрастными пустыми состояниями.
- Bundle ID приложения: `com.decoder.Talk`; App Group: `group.com.decoder.Talk`.
- Схема приложения: `decodersecure://`; Login Flow callback: `nc://` (стандарт Nextcloud) и `decodersecure://`.
- Добавлены `decodersecure://authorize` и Universal Link `https://202.49.176.64.sslip.io/login?platform=ios`.
- Добавлены unit-тесты `NCAuthorizationLinkTests`.

## Сборка

1. Выполните `pod install` на Mac с CocoaPods.
2. Откройте `NextcloudTalk.xcworkspace` в Xcode.
3. Выберите свою команду подписи. Team ID исходного проекта Nextcloud не используется.
4. Соберите схему `NextcloudTalk` и проверьте на своём устройстве.

Сборка и тесты здесь не выполнялись: текущий хост Windows не содержит Xcode, CocoaPods и Simulator.

## GitHub Actions IPA

Workflow `.github/workflows/decodersecure-ipa.yml` запускается на `macos-15-intel` с Xcode 26.3:

- выполняет `pod install`;
- архивирует схему `NextcloudTalk` для физического устройства;
- упаковывает `Payload/NextcloudTalk.app` в `DecoderSecure-unsigned.ipa`;
- публикует artifact `DecoderSecure-unsigned-ipa`.

Запуск: вкладка **Actions → Build DecoderSecure IPA → Run workflow**. Повторный запуск также происходит при изменениях приложения в `master`.

IPA не подписан Apple provisioning profile. Перед установкой на устройство его необходимо переподписать своим сертификатом и профилем, например через Xcode, `ios-deploy` или сторонний signing service.

## Push-уведомления для сообщений и звонков

1. В Apple Developer включите Push Notifications для явного App ID `com.decoder.Talk`. При подписи используйте профиль этого App ID с `aps-environment` и сохраните группу `group.com.decoder.Talk` для приложения и расширения уведомлений. Проверьте подписанную сборку на iPhone.
2. Подключите HTTPS-прокси, который поддерживает Nextcloud Notifications push v2 и отправляет в APNs от имени этого App ID. Для входящих звонков он должен поддерживать VoIP и topic `com.decoder.Talk.voip`. Окружение APNs прокси должно соответствовать профилю подписи. Храните ключ APNs на прокси.
3. Укажите базовый HTTPS URL прокси в переменной репозитория Actions `DECODERSECURE_PUSH_PROXY_URL` или передайте одноимённую настройку Xcode при сборке. Приложение передаст этот адрес серверу Nextcloud при регистрации. В сборке без адреса подписка на доставку отключена.
4. На подписанной сборке откройте приложение, разрешите уведомления и войдите. В журнале проверьте получение токенов APNs и PushKit и подтверждение подписки у Nextcloud и прокси. С другого аккаунта отправьте сообщение и сделайте входящий звонок, пока iPhone заблокирован.

[Регистрация в APNs](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns) · [Протокол Nextcloud Notifications push v2](https://github.com/nextcloud/notifications/blob/master/docs/push-v2.md)

## Universal Link

Custom scheme `decodersecure://authorize` работает без Team ID.

Для Universal Link:

1. Замените `TEAM_ID_PLACEHOLDER` в `server/apple-app-site-association` на Team ID своей команды подписи.
2. Обновите AASA на сервере в `/var/www/html/.well-known/apple-app-site-association` контейнера `nextcloud-aio-nextcloud`.
3. Итоговый appID должен быть `<TEAM_ID>.com.decoder.Talk`.
4. Сохраните Associated Domain `applinks:202.49.176.64.sslip.io` при подписи.

AASA опубликован по адресу:

`https://202.49.176.64.sslip.io/.well-known/apple-app-site-association`

## Проверка

- При запуске адрес сервера уже заполнен и не редактируется.
- `decodersecure://authorize` открывает вход и проверку Talk capabilities.
- После настройки Team ID ссылка `/login?platform=ios` открывает приложение напрямую.
- После веб-авторизации токен возвращается через `decodersecure://`.

Серверное приложение `decodersecure` уже показывает кнопку «Открыть приложение iOS» на iPhone/iPad.

## Исправления цепочки входа

- Адрес сервера проверяется без изменения регистра пути установки Nextcloud.
- Имя пользователя передаётся в Login Flow с URL-кодированием, включая `+`, `&` и кириллицу.
- QR-коды и веб-ответы используют общий разбор данных: поля разделяются до декодирования; дубликаты и неполные значения отклоняются.
- Веб-ответ принимается только для сервера, на котором был начат вход. Одноразовые QR-токены проходят отдельный обмен на постоянный токен.
- Каждая веб-авторизация использует изолированное хранилище cookies.
- Ошибки загрузки предлагают повторить вход; закрытое окно входа не открывается заново после проверки capabilities.
- Ссылки входа запускают проверку сервера после завершения показа окна; повторные нажатия во время проверки блокируются.

Быстрая проверка чистой логики URL и реквизитов: **Actions → Authorization logic tests**.
Workflow собирает тот же исходный файл и те же unit-тесты через Swift Package Manager на Linux.
Полная проверка UIKit/WebKit, сборки приложения и UI-входа остаётся в **Build main target** на macOS.
