# Santo Hotel — Flutter mobile app

Native Android client for the Santo Hotel backend. Guests search availability,
book and pay; signed-in guests manage their reservations; staff get a compact
operations portal. It calls the existing public/staff APIs plus a small
read-only `/api/mobile/**` JSON layer in the main repo — no booking rules or
database tables are duplicated here.

## Features

- **Guest**: home with live rooms/gallery, availability search, room detail and
  photos, quote, checkout, hosted payment (Stripe/Paystack webview or mock),
  booking confirmation, account and booking history.
- **Auth**: guest login/signup and Google sign-in through the web flow.
- **Staff**: today's arrivals/departures, reservation list and detail, room
  status board, payments, and links back to the full web console.
- **Offline-friendly**: branded fallbacks for hotel details, copy and imagery
  when the API is unreachable.
- **Runtime server switch**: Profile → Connection lets a guest point the app at
  an emulator, LAN or production backend without rebuilding.

## Architecture

```
lib/
  app.dart                 MaterialApp.router + themes
  core/config/             app_config.dart (API base URL), content.dart (all copy/details)
  core/network/            Dio client, API exception mapping, cookie jar
  core/storage/            secure session + shared preferences
  core/theme/              brand colours, typography, gradients
  core/widgets/            image, room card, brand mark, search sheet, common UI
  data/                    repositories (auth, catalog, booking, staff)
  models/                  JSON models for catalog, bookings, staff, users
  providers/               Riverpod providers (session, catalog, currency, theme)
  routes/                  GoRouter table
  screens/                 guest, account, auth, booking, staff screens
```

**App content:** every fixed, human-facing detail (brand copy, contact links,
address/coordinates, stay-policy defaults, image fallbacks) lives in
`lib/core/config/content.dart`. Live values from the backend override it at
runtime, so change wording/links/defaults there rather than in screens. Values
marked `TODO` (phone, WhatsApp, social profiles, website domain) must be
confirmed before a store release.

**Server address:** `lib/core/config/app_config.dart` reads `API_BASE_URL`
(default `http://10.0.2.2:3000`, the Android emulator's route to the host).
Override at build time or change it in-app from Profile → Connection.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
# physical phone on the same Wi-Fi: --dart-define=API_BASE_URL=http://192.168.x.x:3000
```

The backend must be running (`npm run dev` in the repo root) and, for a phone,
reachable on the LAN. The app authenticates with the same httpOnly `session`
cookie as the web app; the cookie jar keeps it across requests.

## Run, test, analyse

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

The PowerShell smoke test exercises the same endpoints end-to-end (health,
catalog, availability, quote, login, checkout, payment, cancel) against a
running backend:

```powershell
pwsh -File tool/api_smoke_test.ps1 -BaseUrl http://127.0.0.1:3000
```

It creates one future test reservation in the development database and cancels
it; never run it against production data.

## Build a release APK

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://your-domain.com
```

Signing is read from `android/key.properties` (see `android/key.properties.example`);
that file is git-ignored. Launch icons and splash are generated from
`assets/icon/` via `flutter_launcher_icons` / `flutter_native_splash`
(configuration in `pubspec.yaml`).

## API endpoints used

| Area | Endpoints |
| ---- | --------- |
| Mobile JSON | `/api/mobile/health`, `/catalog`, `/availability`, `/rooms/[slug]`, `/bookings/[reference]`, `/staff/overview`, `/staff/rooms` |
| Existing public API | `/api/public/availability`, `/quote`, `/checkout`, `/payments/*` |
| Auth | `/api/auth/login`, `/signup`, `/me`, `/logout` |
| Staff | `/api/staff/bookings`, `/api/staff/rooms` |
