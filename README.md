# Driftlog

A private daily journal, built with Flutter. It works on the same journal as
the Driftlog web app, and keeps a copy on the phone so it opens and saves
without a connection.

## Getting started

Requires Flutter 3.47 or later (Dart 3.13.4+).

```sh
flutter pub get
flutter run
```

That opens a sample journal: any email with a password of 8 or more characters
signs in, and changes are gone after a restart. To use a real one, copy
`env.example.json` to `env.json`, put in the address of your Driftlog web app,
and run:

```sh
flutter run --dart-define-from-file=env.json
```

The web app has to serve the mobile API (`/api/app/...`). Release builds need
an `https` address. For a web app running on your own computer, the Android
emulator reaches it at `http://10.0.2.2:3000`.

## Project structure

Code is grouped by feature. Tests mirror `lib/`.

```
lib/
  main.dart        Entry point
  app/             Root widget and the router
  core/
    backend/       API client, session, sync and the files on the phone
    format/        Dates, counts and ids
    journal/       Entries, tags, people and the JournalStore
    photos/        Shrinks pictures before they're uploaded
    routing/       Every path in the app
    theme/         Colours, type and the light and dark themes
    widgets/       Building blocks several features use
  features/
    analytics/  auth/  calendar/  connections/  entries/  people/  photos/
    search/  settings/  storylines/  tags/  timeline/  trash/
```

## How it stays in sync

Screens read `JournalStore` and change it directly, so they never wait.
`JournalSync` passes each change on to the server:

- Changes join a queue on disk and are sent in order. The queue survives
  restarts and waits out bad connections.
- The server's copy is fetched on start, on return to the app and on pull to
  refresh. It's only taken when the queue is empty.
- If an entry was changed elsewhere too, the server keeps both: the other text
  goes into the entry's history. Text for an entry that was deleted elsewhere is
  saved as a new one.
- Signing out removes the journal from the phone.

Restoring a version, making a share link or token, exporting and testing a
backup need a connection. Importing from Reflection is done on the web.

## Conventions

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
