# DecoderSecure iOS — QA сценарии

## Окружение

- Симулятор GitHub Actions: iPhone 17, iOS 26.2, Xcode 26.3, macOS 15 (arm64).
- Тестовый сервер: Nextcloud stable35, Talk stable35, Notifications stable35, PHP 8.3, SQLite.
- Приложение запускается с `-TestEnvironment`; используется изолированный тестовый аккаунт `admin`.
- Полный прогон: unit + integration + XCUITest, три итерации с повтором нестабильных тестов.
- Быстрые Foundation-тесты авторизации отдельно выполняются в Swift 6.2 на Linux.

## Автоматизированные сценарии DecoderSecure

| ID | Сценарий | Шаги | Ожидаемый результат | Тест |
| --- | --- | --- | --- | --- |
| DS-QA-00 | Иконки и холодный запуск | Проверить AppIcon, launchscreen и логотипы `1x/2x/3x`; запустить приложение в каждом UI-тесте | AppIcon 1024 × 1024 без alpha; launchscreen 200/400/600 px; логотипы масштабируются корректно; запуск не падает | `Scripts/validate_brand_assets.py` + все XCUITest |
| DS-QA-01 | Пустой список чатов | Удалить комнаты через OCS API, войти, дождаться пустого состояния | Заголовок и иллюстрация доступны; кнопка «Start chat» видима, нажимается, имеет высоту не менее 44 pt и не выходит за экран | `UIDecoderSecureTest.testEmptyStateAndStartChat` |
| DS-QA-02 | Создание чата из пустого состояния | Нажать «Start chat», затем «Cancel» | Открывается нативный экран «New conversation» и без ошибок возвращается в список | `UIDecoderSecureTest.testEmptyStateAndStartChat` |
| DS-QA-03 | Увеличенный системный шрифт | Запустить с `UICTContentSizeCategoryAccessibilityXXL`, открыть пустой список | Текст и кнопка остаются доступными; кнопка не обрезана и находится в пределах экрана | `UIDecoderSecureTest.testEmptyStateWithAccessibilityTextSize` |
| DS-QA-04 | Поиск чатов | Создать две комнаты, ввести уникальное имя одной из них | Найденная комната отображается, вторая скрыта; поиск закрывается системной кнопкой | `UIDecoderSecureTest.testConversationSearch` |
| DS-QA-05 | Диагностика в тёмной теме | Войти, открыть профиль → Settings → Diagnostics | Экран Diagnostics открывается без падения, строка Reachable? загружается, возврат работает | `UIDecoderSecureTest.testDiagnosticsInDarkMode` |
| DS-QA-06 | Browser Login Flow | Ввести адрес, открыть WebView, ввести логин/пароль, подтвердить доступ | Создаётся аккаунт, открывается список чатов | `UILoginTest.testLogin` |
| DS-QA-07 | Логика callback и QR | Проверить `nc://`, `decodersecure://`, Unicode, `+`, `&`, неполные и подменённые данные | Валидные реквизиты декодируются; дубликаты, чужой сервер и повреждённые ссылки отклоняются | `NCAuthorizationLinkTests` + Authorization logic tests |
| DS-QA-08 | Создание и удаление чата | Создать комнату, открыть настройки, удалить, обновить список | Комната удалена в UI и на сервере, не возвращается после refresh | `UIRoomTest.testCreateAndDeleteConversation` |
| DS-QA-09 | Вход в открытый чат и выход | Найти открытую комнату, войти, покинуть через настройки | Участие удалено на сервере, комната исчезла из списка | `UIRoomTest.testJoinAndLeaveConversation` |
| DS-QA-10 | Сообщения и поиск сообщения | Отправить уникальное сообщение, найти его, открыть контекст | Сообщение отправлено и найдено, контекст открывается | `UIRoomTest.testMessageSearch` |
| DS-QA-11 | Вложения и цитирование | Отправить изображение и ответ с цитатой | Preview и отправленное вложение открываются, цитата связана с исходным сообщением | `UIRoomTest.testShareImage`, `testMessageQuoting` |
| DS-QA-12 | Звонок | Войти в комнату, начать и завершить звонок | Экран звонка открывается, управление и завершение работают | `UICallTest.testCallView` |

## Дополнительное покрытие

- Комнаты, участники, права, lobby и react-only: `UIRoomTest`, `IntegrationRoomTest`.
- Сообщения, реакции, редактирование, напоминания и опросы: `IntegrationChatTest`.
- Capabilities, включая отсутствующие данные сервера: `UnitServerCapabilities`.
- Подпись, сеть, Realm, загрузки, сообщения и WebRTC: остальные unit/integration suites таргета `NextcloudTalkTests`.

## Что не считается автоматически проверенным

- Установка IPA и работа на физическом iPhone: требуется переподпись и отдельное устройство.
- Визуальная проверка на всех размерах iPhone, Dynamic Island и при открытой клавиатуре: выполняется отдельно; автотесты проверяют только указанные доступность и границы элементов.
- Universal Link с production Team ID: зависит от замены `TEAM_ID_PLACEHOLDER` в AASA на сервере.
- Реальные push-уведомления и микрофон/камера на физическом устройстве.

Релиз допускается после успешного IPA, Authorization logic tests и полного прогона stable35. Любой failed UI/integration тест блокирует релиз до исправления или явно документированного решения.
