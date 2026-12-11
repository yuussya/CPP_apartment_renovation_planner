# Налаштування Firebase, Analytics та Sentry (лабораторна №4)

## 1. Інструменти
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

## 2. Проєкт Firebase
1. https://console.firebase.google.com → **Add project** (увімкніть Google Analytics).
2. У корені Flutter-проєкту:
```bash
flutter pub get
flutterfire configure          # оберіть проєкт і платформу Web
```
Команда **перезаписує** `lib/firebase_options.dart` (до цього там заглушка).

## 3. Authentication (Firebase Console → Build → Authentication)
- **Sign-in method → Email/Password → Enable** (обов'язково).
- **Sign-in method → Google → Enable** (вкажіть support email) — потрібен для кнопки «Continue with Google» та зв'язування акаунтів.
- **Settings → Authorized domains**: `localhost` додано за замовчуванням.
- (За бажанням) **Templates → Password reset**: змініть текст листа.

## 4. Analytics
Події відправляються автоматично (`screen_view`, `login`, `sign_up`) та вручну
(`logout`, `password_reset_requested`, `profile_updated`, `account_linked`).
Результат: Firebase Console → **Analytics → Realtime / Events** (дані з'являються
за кілька хвилин; для миттєвої перевірки встановіть розширення Chrome
«Google Analytics Debugger» і відкрийте **DebugView**).

## 5. Sentry (замість Crashlytics — Crashlytics не підтримує Web)
1. https://sentry.io → **Create project → Flutter** → скопіюйте **DSN**.
2. Запуск із DSN:
```bash
flutter run -d chrome --dart-define=SENTRY_DSN=https://<key>@<org>.ingest.sentry.io/<id>
```
3. У застосунку: **Settings → Diagnostics → Send test error to Sentry**.
4. Sentry → **Issues** — з'явиться `StateError: Test error: Apartment Planner lab 4`.

## 6. Сценарії для скриншотів звіту
| # | Сценарій | Де |
|---|----------|----|
| 1 | Помилки валідації форми реєстрації | Create account → «Create account» з порожніми полями |
| 2 | Невдалий вхід (невірний пароль) | Sign In |
| 3 | Стан завантаження кнопки | Sign In (швидко зробіть скриншот) |
| 4 | Успішна реєстрація / вхід | Overview із привітанням |
| 5 | Лист відновлення + блокування повторного надсилання | Forgot password → «Resend email in …s» |
| 6 | Зміна імені та фото | Settings → Change |
| 7 | Зміна пароля (успіх / невірний поточний пароль) | Settings → Security |
| 8 | Зв'язування Google | Settings → Link Google |
| 9 | Firebase Console: Sign-in method, Users | Authentication |
| 10 | Firebase Console: Analytics | Analytics |
| 11 | Sentry: Issues | sentry.io |


---

# Лабораторна №6: Cloud Firestore та Firebase Storage

## 1. Firestore
1. Firebase Console → **Build → Firestore Database → Create database** (регіон, режим **Production**).
2. Вкладка **Rules** → вставте вміст файлу `firestore.rules` → **Publish**.
3. Колекції створюються автоматично під час першого збереження:
   `users/{uid}/projects`, `users/{uid}/rooms`, `users/{uid}/tasks`, `users/{uid}/expenses`.

## 2. Storage
1. **Build → Storage → Get started** (потрібен тариф Blaze для нових bucket'ів; регіон us-central1 / us-east1 / us-west1 має безкоштовний рівень).
2. Вкладка **Rules** → вставте вміст `storage.rules` → **Publish**.
3. Повторно виконайте `flutterfire configure`, щоб у `firebase_options.dart` з'явився `storageBucket`.
4. Для Web потрібен CORS для зображень (лише якщо обкладинки не відображаються):
   `gsutil cors set cors.json gs://<bucket>` з `[{"origin":["*"],"method":["GET"],"maxAgeSeconds":3600}]`.

## 3. Залежності та платформи
```bash
flutter pub get
```
- iOS: додайте у `ios/Runner/Info.plist` ключ `NSPhotoLibraryUsageDescription` (для `image_picker`).
- Web / Android додаткових налаштувань не потребують.

## 4. Сценарії для скриншотів звіту
| # | Сценарій | Де |
|---|----------|----|
| 1 | Колекції та документи | Firebase Console → Firestore → Data |
| 2 | Правила | Firestore → Rules; Storage → Rules |
| 3 | Список проєктів / завдань / витрат із хмари | Projects, Tasks, Spendings |
| 4 | Створення проєкту з обкладинкою (стан «Uploading image…») | Projects → Add Project |
| 5 | Файл у Storage | Firebase Console → Storage → Files |
| 6 | Редагування і видалення | Форми Edit / Delete |
