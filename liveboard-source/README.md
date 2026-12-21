# Liveboard — Flutter Web и Android

[Открыть Liveboard](https://r1go0.github.io/liveboard/) · [Скачать APK](https://r1go0.github.io/liveboard/Liveboard.apk) · [Сборки GitHub Actions](https://github.com/R1GO0/R1GO0.github.io/actions/workflows/deploy-liveboard.yml)

Liveboard показывает профили из Supabase и позволяет создавать, редактировать и удалять заметки. Веб-версия и APK собираются из одного Flutter-проекта в этой папке.

## Как проверить

1. Нажмите **«Заметки без входа» → «Новая заметка»**. Введите текст и нажмите **«Сохранить»**. Откройте заметку снова и измените текст. После перезагрузки страницы или перезапуска приложения откройте тот же раздел. Запись останется в SQLite на устройстве. В браузере SQLite использует IndexedDB.
2. Для облачной записи вернитесь к форме входа. На сайте выберите **«Войти по почте»**. В Android эта форма открывается сразу. Можно зарегистрироваться и подтвердить адрес по письму. На сайте также есть вход через Firebase.
3. После входа откройте **«Мои заметки»**, сохраните запись и обновите список. Войдите тем же способом в тот же аккаунт на другом устройстве, чтобы увидеть запись из Supabase. Доступ к ней ограничен владельцем. Для удаления нажмите значок корзины и подтвердите действие.

Заметки без входа доступны любому, кто пользуется этим профилем браузера или установленным приложением. Они не отправляются в облако. Очистка данных сайта или приложения удаляет их.

| Возможность | Где посмотреть |
| --- | --- |
| Авторизация | [Firebase и Supabase](lib/main.dart), [вход по почте](lib/email_sign_in.dart) |
| Чтение БД | [Профили и Realtime](lib/main.dart), [загрузка заметок](lib/notes_database.dart) |
| Запись в БД | [Добавление, изменение и удаление в Supabase и SQLite](lib/notes_database.dart), [правила доступа](supabase/migrations/) |
| Исходники Flutter | [lib](lib/), [pubspec.yaml](pubspec.yaml), [android](android/), [web](web/) |
| Сборка Web в Actions | [deploy-liveboard.yml](../.github/workflows/deploy-liveboard.yml) |
| Flutter Web на Pages | [r1go0.github.io/liveboard](https://r1go0.github.io/liveboard/) |
| Android APK | [Liveboard.apk](https://r1go0.github.io/liveboard/Liveboard.apk) и артефакт `Liveboard-Android` в Actions |
| FutureBuilder | [Строка для уведомления](lib/notifications.dart) и [список заметок](lib/notes.dart) с загрузкой, пустым списком и повтором при ошибке |
| Navigator | [Именованный маршрут](lib/main.dart) и [переходы к списку и редактору](lib/notes.dart) с возвратом результата сохранения |

## Уведомления и запуск

1. Нажмите на колокольчик рядом с заголовком Liveboard или своим именем. Вход не требуется. В [main.dart](lib/main.dart) маршрут `/notifications` зарегистрирован в `MaterialApp.routes`. Кнопка открывает его через `Navigator.pushNamed`. Стрелка возвращает на исходный экран.
2. В [notifications.dart](lib/notifications.dart) функция `_prepareNotification()` возвращает `Future<String>`. Во время трёхсекундного ожидания через `Future.delayed` виден индикатор. После инициализации `FutureBuilder<String>` выводит строку из `snapshot.data`. При ошибке он показывает подсказку. Будущее сохраняется в состоянии экрана, поэтому поворот телефона не запускает ожидание заново.
3. Нажмите **«Показать уведомление»** и при необходимости разрешите показ. Библиотека [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications/versions/23.0.3) выводит текст из предпросмотра в системном уведомлении Android или браузера. Повторное нажатие заменяет предыдущее уведомление.
4. В браузере нужен HTTPS или localhost, поддержка Notification API и service worker. Если уведомления заблокированы, разрешите их в настройках сайта. Уведомление создаётся на этом устройстве при нажатии кнопки. Доставка с сервера при закрытом сайте потребовала бы отдельной настройки Web Push.
5. При загрузке [index.html](web/index.html) сразу показывает [значок Liveboard](web/liveboard.svg). Событие `flutter-first-frame` убирает заставку. В [ресурсах Android](android/app/src/main/res/) заданы значок приложения, фон запуска и заставка для Android 12 и новее.

[Тесты уведомлений](test/notifications_test.dart) проверяют именованный переход, длительность ожидания, текст, запрос доступа, отказ, повторную попытку и выход до завершения загрузки.

APK для учебной установки собран в режиме release с тестовой подписью Android. Ключ тестовой подписи может отличаться между запусками Actions. Перед переустановкой сохраните важные локальные записи.

## Публикация

В настройках GitHub Pages используется источник **GitHub Actions**. При обновлении `main` процесс публикует файлы сайта из репозитория и заменяет старую папку `liveboard/` результатом сборки из `liveboard-source/`. Если изменились только другие разделы, Actions может повторно использовать проверенную сборку. После замены `SUPABASE_PUBLISHABLE_KEY` увеличьте номер сборки в `pubspec.yaml`, чтобы создать новый кэш. Ручной запуск **Build and deploy Liveboard → Run workflow** собирает приложение заново без использования кэша готового приложения.

## Run locally

The project URL is prefilled in `env.example.json`. Copy it to `env.json` and paste the full **Publishable key** from Supabase into that file. Do not use a value from **Secret keys**.

```powershell
flutter pub get
dart run sqflite_common_ffi_web:setup
flutter analyze
flutter test
flutter run -d chrome --dart-define-from-file=env.json
```

To build the website and the Android APK, use Flutter 3.47.4 and install Android SDK Platform 37:

```powershell
flutter build web --release --base-href /liveboard/ --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

The Web build uses the CanvasKit files from the same Flutter release under `/liveboard/canvaskit/`. The SQLite setup command generates `web/sqlite3.wasm` and `web/sqflite_sw.js`. For email confirmation and web OAuth, add `https://r1go0.github.io/liveboard/` to **Supabase → Authentication → URL Configuration → Redirect URLs**. For Firebase Google/GitHub popup sign-in, add `r1go0.github.io` to **Firebase Authentication → Settings → Authorized domains**.

Do not open `web/index.html` by double-clicking it. Flutter must serve the app over HTTP; `flutter run` does this for development. The production files are generated in `build/web` and must also be hosted over HTTP/HTTPS. Never put a Supabase secret or `service_role` key in a browser app.

## Supabase database setup

For a new project, enable email/password sign-in and apply the SQL files in [supabase/migrations](supabase/migrations/) once in timestamp order. The `liveboard_notes` table uses the verified token issuer and subject to identify each owner, including Firebase users with non-UUID IDs. The client can write only the note body and modification time. Run [the SQL access checks](supabase/tests/liveboard_notes.sql) in the SQL Editor. They roll back their test data.

The following steps apply to the existing profile directory, which is separate from the notes table.

1. In **Authentication → URL Configuration**, add the local site origin printed by Flutter and the deployed website URL to the redirect allow list.
2. Run [`SUPABASE_SETUP.sql`](SUPABASE_SETUP.sql) in **SQL Editor**. It enables RLS on your existing `public.users` table, allows authenticated users to read only `username` and `avatar_url`, and enables Realtime for the table.
3. The screenshot's `users` table has no owner column, so this setup intentionally shows the same profile directory to every signed-in user. The app requests only `username, avatar_url`; it never reads the `password` column.

The `password` column shown in the table should not contain real passwords. Social login is handled by Supabase Auth, which stores credentials separately. Migrate any real account credentials to Supabase Auth before removing that column; do not copy passwords into Flutter or expose the table through the public API.

## OAuth providers

Google and GitHub use **Firebase Authentication**. Enable both providers in **Firebase Console → Authentication → Sign-in method** and configure their OAuth credentials there. The GitHub OAuth app must include the callback URL shown in Firebase's GitHub provider settings. The Firebase web app config in `main.dart` is public client configuration; never put a Firebase service-account private key in this repository. The Supabase Edge Function `firebase-role-claim` validates Firebase ID tokens and adds the `role: authenticated` custom claim using the `FIREBASE_SERVICE_ACCOUNT_JSON` Supabase Function secret. The Flutter app calls this function after Firebase sign-in, then uses a separate token-backed Supabase client for database/Realtime access. Do not configure Firebase Admin credentials in GitHub Actions or the browser.

### Apple

For web OAuth, Apple requires an Apple Developer account and a Services ID associated with an App ID that has Sign in with Apple enabled. Configure the Services ID's website domain and register the Supabase callback URL shown in the Apple setup guide. In Supabase's Apple provider form, enter that Services ID as the client ID and the generated Apple client secret. Keep the `.p8` private key safe; do not add it to this project. See [Supabase's Apple setup](https://supabase.com/docs/guides/auth/social-sign-in/auth-apple).

### Yandex and VK

The buttons call `custom:yandex` and `custom:vk`. Supabase custom providers are configured in **Authentication → Providers → New Provider**. Choose manual OAuth2 configuration, create the provider using the matching identifier, and register the callback URL displayed by Supabase in the Yandex/VK app settings. Provider client secrets stay in Supabase, never in Flutter. See [Supabase custom OAuth/OIDC setup](https://supabase.com/docs/guides/auth/custom-oauth-providers).

Yandex documents these OAuth URLs: authorization `https://oauth.yandex.ru/authorize`, token `https://oauth.yandex.ru/token`, profile `https://login.yandex.ru/info?format=json`. Yandex's profile API documents an `Authorization: OAuth` header; test the custom provider after setup because the generic OAuth2 user-info flow may not match this header convention. If it fails, it needs a server-side adapter rather than a secret in the browser.

For VK, create a VK ID web app and use the exact callback URL from the Supabase custom provider form. The button is wired to `custom:vk`, but the login still needs to be tested with the credentials and current web-app settings; if VK's flow does not fit the generic OAuth exchange, it needs a server-side adapter. Do not use older `oauth.vk.com` instructions unless VK's current developer console specifically offers that legacy flow.

## Realtime list

After the first profile query, the app subscribes to changes in `public.users`. A Realtime event triggers another read of only `username, avatar_url`, and the page redraws with the updated list. For this to work, the table must be in the `supabase_realtime` publication and RLS must grant the authenticated read policy from the SQL file.
