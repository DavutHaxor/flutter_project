# TechBlog

A small Flutter tech-blog reader/editor app, organized into feature modules
(see **Project structure** below).

## Features
- News feed of posts as image cards, with Reddit-style up/down votes
- Save (bookmark) posts; Profile lists Saved and Upvoted posts
- Comments with emoji reactions (👍 ❤️ 😂 😮 😢 🔥)
- Categories tab with per-category filtering
- Auth (Supabase) + profile; writers/admins can create & delete posts
- Light/dark theme: **System / Light / Dark**, remembered across restarts

## Stack
- Flutter (`environment.sdk: ^3.13.4`), Material 3
- `supabase_flutter` — auth + `posts` / `likes` / `profiles` data
- `cached_network_image`, `intl`, `shared_preferences`

## Project structure
The app is split into a shared `core` layer, a state layer, and one folder
per feature. UI never talks to Supabase directly — it goes through a feature's
repository.

```
lib/
├── main.dart                     # entry point: init Supabase + run app
├── app.dart                      # TechBlogApp root (MaterialApp + theme)
├── core/                         # cross-cutting, feature-agnostic code
│   ├── config/supabase_config.dart
│   ├── theme/app_colors.dart
│   ├── theme/app_theme.dart
│   ├── utils/image_cache.dart
│   └── widgets/                  # shared widgets (AuthorChip, top bar)
├── state/app_state.dart          # AppState: composes the per-feature controllers
└── features/
    ├── shell/                    # bottom-nav scaffold
    ├── posts/                    # news feed, reader, editor, author page
    │   ├── models/               # Post
    │   ├── data/                 # PostRepository (posts + likes)
    │   └── presentation/
    ├── categories/               # category grid + filtering
    │   ├── models/               # Category + categories list
    │   └── presentation/
    └── auth/                     # sign in/up, profile, delete account
        ├── data/                 # AuthRepository
        └── presentation/
```

Conventions:
- **Models** are plain data classes with a `fromMap` factory.
- **Data** holds one repository per feature; all Supabase calls live here.
- **State**: each feature owns a focused `ChangeNotifier` in `state/`
  (`AuthController`, `PostsController`, `LikesController`,
  `FavoritesController`, `CategorySelection`; `ThemeController` in core).
  `AppState` composes them, wires cross-cutting reactions (user change ->
  reload likes/favorites). Widgets listen to the specific controllers they
  render (`Listenable.merge([appState.auth, appState.likes])`), never to
  the whole app state.
  Repositories are constructor-injected, so everything is testable with fakes.
- **Presentation** holds pages/widgets; it reads/writes through `appState.<controller>`.

## Setup
Database: run every file in `supabase/migrations/` (oldest first) in the
Supabase SQL editor.

Supabase URL/key are injected at build time (never committed). Copy
`env/supabase.example.json` to `env/supabase.json` (git-ignored) and fill it in.

```sh
flutter pub get
flutter run --dart-define-from-file=env/supabase.json
```

## Mascot art
- Owl drawing: `assets/branding/byte_source.jpg` (plain paper background).
  `flutter test tool/generate_icons_test.dart` rebuilds `byte.png` and all
  launcher icons from it.
- Owl video -> transparent animated WebP (needs ffmpeg:
  `winget install --id Gyan.FFmpeg -e`):
  `.	oolideo_to_webp.ps1 -Video path	oyte_knock.mp4`
  writes `assets/branding/byte_knock.webp`.

## Build / test
```sh
flutter analyze              # lint
flutter test                 # unit tests
flutter build apk --release --dart-define-from-file=env/supabase.json
```
