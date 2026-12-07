# UrbanHeatAI — Android, iOS и веб

Один и тот же код (`www/index.html`) работает тремя способами: как веб-приложение (PWA), как Android-приложение (APK/AAB) и как iOS-приложение. Нативные сборки делаются через [Capacitor](https://capacitorjs.com).

## Что в папке

| Путь | Назначение |
|---|---|
| `www/index.html` | Всё приложение (RU / UZ / EN) |
| `www/manifest.webmanifest`, `www/sw.js`, `www/icons/` | Установка как PWA и работа без интернета после первого запуска |
| `capacitor.config.json`, `package.json` | Проект Capacitor (Android + iOS) |
| `scripts/copy-vendor.js` | Кладёт библиотеки карты и 3D внутрь приложения (`www/vendor`), чтобы не зависеть от CDN |
| `scripts/patch-native.js` | Добавляет разрешения: геолокация, камера, фото |
| `assets/` | Иконка и заставка для генерации всех размеров |
| `.github/workflows/android.yml` | Сборка APK в облаке GitHub без Android Studio |

## Способ 1. Сразу на телефон (PWA, Android и iPhone)

1. Загрузите содержимое папки `www/` на любой HTTPS-хостинг (GitHub Pages, Netlify, Vercel).
2. Откройте ссылку на телефоне:
   - **Android, Chrome:** меню ⋮ → «Установить приложение»;
   - **iPhone, Safari:** «Поделиться» → «На экран „Домой“».

Приложение появится с иконкой, откроется на весь экран, а после первого запуска будет открываться и без интернета. Для карты, погоды и почвы интернет всё равно нужен.

## Способ 2. Android APK в облаке, без установки программ

1. Создайте репозиторий на GitHub и загрузите в него эту папку целиком, вместе со скрытой папкой `.github`.
2. Откройте вкладку **Actions** → **Android APK** → **Run workflow**.
3. Через 5–10 минут скачайте артефакт `UrbanHeatAI-debug-apk` и установите APK на телефон (разрешите установку из неизвестных источников).

## Способ 3. Сборка на компьютере

Нужно: Node.js 20+, для Android — Android Studio (JDK 21), для iOS — Mac с Xcode.

```bash
npm install
npm run build              # библиотеки → www/vendor
npx cap add android        # один раз
npx cap add ios            # один раз, только на Mac
npm run icons              # иконки и заставки из assets/
npm run android            # синхронизация + разрешения + открытие Android Studio
npm run ios                # то же для Xcode
```

- **Android Studio:** Build → Generate Signed Bundle / APK. Для Google Play нужен AAB.
- **Xcode:** выберите свою команду (Signing & Capabilities), затем Product → Archive. Для установки на iPhone и публикации в App Store нужен аккаунт Apple Developer.

Публикация: Google Play берёт разовый взнос за аккаунт разработчика, Apple Developer Program — ежегодный. Актуальные цены уточняйте на сайтах магазинов.

## Разрешения

`npm run patch` добавляет их автоматически:

- **Android:** `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`;
- **iOS:** `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`.

В нативной сборке геолокация идёт через плагин `@capacitor/geolocation`, в браузере — через стандартный `navigator.geolocation`.

## Внешние сервисы (бесплатные, без ключа)

- Карта: OpenStreetMap, Esri World Imagery.
- Погода и ветер: Open-Meteo; климат прошлого года — Open-Meteo Archive.
- Почва: ISRIC SoilGrids (глина, песок, pH; модель с шагом 250 м).
- Название места: Nominatim (OpenStreetMap).
- NDVI: Sentinel Hub (нужен ваш временный токен).

Если сервис недоступен, приложение берёт региональную оценку и прямо об этом пишет.

## Что нужно для полноценного запуска (сервер)

Сейчас прогресс, чаты, отзывы и организации хранятся на устройстве, а ответы в чатах симулируются. Чтобы пользователи видели друг друга, нужен сервер: например, Firebase (Authentication + Firestore + Storage) или Supabase. Подключать его стоит в одном месте — к объекту состояния `S` и функциям `save`, `openDM`, `botReply`.
