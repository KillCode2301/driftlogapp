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
  app/             Root widget and the router
  core/
    format/        Dates and counts as text
    journal/       Entries, tags, people and the in-memory JournalStore
    routing/       Every path in the app
    theme/         Colours, type and the light and dark themes
    widgets/       Building blocks several features use
  features/
    analytics/  auth/  calendar/  connections/  entries/  people/  photos/
    search/  settings/  storylines/  tags/  timeline/  trash/
```

The app is UI only for now. `JournalStore` starts with invented sample entries
and forgets changes on restart, and any email with a password of 8 or more
characters signs in. Actions that need the server say so in a message.

Import widgets from `package:material_ui/material_ui.dart`, not
`package:flutter/material.dart`: the router uses the former, and the two don't
share themes.

Each feature owns its folder, split into layers. Add a layer only when the
feature needs it:

| Layer           | Contains                                         |
| --------------- | ------------------------------------------------ |
| `presentation/` | Pages, widgets and UI state                      |
| `domain/`       | Models and business rules, no Flutter imports    |
| `data/`         | Repositories, API clients and local storage      |

Rules:

- `core/` never imports from `features/` or `app/`.
- Features do not import each other. Move shared code to `core/`, and link to
  other features' pages with `core/routing/routes.dart`.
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
