# Apartment Renovation Planner (Flutter Web)

Лабораторна робота №6 — Cloud Firestore, Firebase Storage, Provider (розділи Dashboard, Projects, Rooms, Tasks, Spendings, Settings).
Дані синхронізуються в реальному часі (Firestore snapshots); демо-дані завантажуються кнопкою на Dashboard або в Settings → Demo data.
Попередня: Лабораторна робота №4 — автентифікація та інтеграція з Firebase.

## Що реалізовано
- Firebase Authentication: реєстрація, вхід (email/пароль), вхід через Google, відновлення пароля,
  вихід, відновлення сеансу, керування профілем (ім'я, фото за HTTPS-посиланням, зміна пароля),
  зв'язування Google з акаунтом.
- Firebase Analytics: `screen_view`, `login`, `sign_up` та власні події.
- Звітування про помилки: Sentry (Crashlytics не підтримує Web).
- Валідація форм (`Form` + `GlobalKey<FormState>`), стани завантаження, зрозумілі повідомлення про помилки.
- `AuthRepository` відокремлює бізнес-логіку Firebase від інтерфейсу.

## Структура
```
lib/
  main.dart, app.dart, setup_error_app.dart, firebase_options.dart
  core/
    router/    # маршрути та захист приватних екранів
    services/  # AppServices, AnalyticsService, ErrorReportingService
    theme/     # кольори, відступи, тема
    utils/     # validators.dart
    widgets/   # перевикористовувані віджети
  data/        # mock-дані дашборда
  features/
    auth/{data,screens}   # AuthRepository, AuthException, AppUser; login/register/forgot
    home/screens/
    profile/{data,screens,widgets}
    common/screens/
test/validators_test.dart
```

## Запуск
Спершу виконайте кроки з [FIREBASE_SETUP.md](FIREBASE_SETUP.md) (`flutterfire configure`).
```bash
flutter pub get
flutter run -d chrome --dart-define=SENTRY_DSN=<ваш DSN>   # DSN необов'язковий
flutter test
```


## Лабораторна №7: середовища та CI/CD (Web)
Два середовища задаються файлами `config/dev.json` і `config/prod.json` (параметри `APP_ENV`, `APP_NAME`, `ENABLE_LOGGING`, `SHOW_ENV_BANNER`).
```bash
flutter run -d chrome --dart-define-from-file=config/dev.json    # dev
flutter run -d chrome --dart-define-from-file=config/prod.json   # prod
flutter build web --release --dart-define-from-file=config/prod.json
```
CI/CD: `.github/workflows/ci-cd.yml` (GitHub Actions) - analyze, test, build, публікація у Firebase Hosting
(`main` -> prod, live; `develop` -> dev, preview-канал `dev`). Потрібні Secrets: `FIREBASE_SERVICE_ACCOUNT`,
`FIREBASE_PROJECT_ID`, за бажанням `SENTRY_DSN`. Налаштування Hosting: `firebase.json`.
