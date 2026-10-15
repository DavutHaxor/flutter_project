# TechBlog

A small Flutter tech-blog reader/editor app. The whole UI lives in
`lib/main.dart`.

## Features
- News feed of posts as image cards, with likes
- Categories tab with per-category filtering
- Auth (Supabase) + profile; writers/admins can create & delete posts
- Light/dark theme: **System / Light / Dark**, remembered across restarts

## Stack
- Flutter (`environment.sdk: ^3.13.4`), Material 3
- `supabase_flutter` — auth + `posts` / `likes` / `profiles` data
- `cached_network_image`, `intl`, `shared_preferences`

## Setup
Supabase URL/key are constants at the top of `lib/main.dart`.

```sh
flutter pub get
flutter run              # debug on a connected device/emulator
```

## Build / test
```sh
flutter analyze              # lint
flutter test                 # unit tests
flutter build apk --release  # Android APK
```
