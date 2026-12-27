# Driftlog

A private daily journal, built with Flutter.

## Getting started

Requires Flutter 3.47 or later (Dart 3.13.4+).

```sh
flutter pub get
flutter run
```

## Project structure

Code is grouped by feature. Tests mirror `lib/`.

```
lib/
  main.dart        Entry point
  app/             Root widget and app-wide wiring
  core/            Code shared by several features (theme, utilities)
  features/
    home/
      presentation/
```

Each feature owns its folder, split into layers. Add a layer only when the
feature needs it:

| Layer           | Contains                                         |
| --------------- | ------------------------------------------------ |
| `presentation/` | Pages, widgets and UI state                      |
| `domain/`       | Models and business rules, no Flutter imports    |
| `data/`         | Repositories, API clients and local storage      |

Rules:

- `core/` never imports from `features/` or `app/`.
- Features do not import each other. Move shared code to `core/`, and connect
  features in `app/`.
- Use `package:driftlogapp/...` imports (enforced by the linter).

## Adding a feature

1. Branch from an up-to-date `main`:

   ```sh
   git switch main
   git pull
   git switch -c feature/<name>
   ```

2. Add the code in `lib/features/<name>/` and its tests in
   `test/features/<name>/`.
3. Check it:

   ```sh
   dart format .
   flutter analyze
   flutter test
   ```

4. Push the branch and open a pull request into `main`.
