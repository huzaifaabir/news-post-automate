# News Post Automate

Android application for connecting multiple news websites and publishing articles from one mobile app.

## Current stage

The repository contains the initial Flutter UI scaffold:
- Premium dark theme
- Empty first-run home screen (no portals preconfigured)
- Create automation form
- Website platform selector
- Credential form with password visibility toggle

The Connect action is intentionally not wired yet. A secure backend and website adapter must be implemented before credentials can be submitted or publishing can happen.

## Planned architecture

- Flutter Android app
- Node.js + Express backend on Render
- MongoDB for users, portal configurations and publishing history
- WordPress integration plugin for Odhikar News
- Per-website account capabilities determine publish status
- Future portal adapters for other platforms

## Build

Install Flutter stable and Android SDK, then run:

```bash
flutter pub get
flutter run
flutter build apk --release
```

The release APK will be generated at:

`build/app/outputs/flutter-apk/app-release.apk`

## Security

Never commit website passwords, API tokens, signing keys, or production environment variables. Prefer WordPress Application Passwords or a dedicated integration credential over a primary administrator password.
