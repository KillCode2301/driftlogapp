import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/routing/routes.dart';
import 'package:driftlogapp/features/analytics/presentation/analytics_page.dart';
import 'package:driftlogapp/features/auth/presentation/sign_in_page.dart';
import 'package:driftlogapp/features/calendar/presentation/calendar_page.dart';
import 'package:driftlogapp/features/connections/presentation/connections_page.dart';
import 'package:driftlogapp/features/entries/presentation/entry_editor_page.dart';
import 'package:driftlogapp/features/entries/presentation/entry_page.dart';
import 'package:driftlogapp/features/entries/presentation/history_page.dart';
import 'package:driftlogapp/features/people/presentation/constellation_page.dart';
import 'package:driftlogapp/features/people/presentation/people_page.dart';
import 'package:driftlogapp/features/people/presentation/person_page.dart';
import 'package:driftlogapp/features/photos/presentation/photos_page.dart';
import 'package:driftlogapp/features/search/presentation/search_page.dart';
import 'package:driftlogapp/features/settings/presentation/settings_page.dart';
import 'package:driftlogapp/features/storylines/presentation/storyline_page.dart';
import 'package:driftlogapp/features/storylines/presentation/storylines_page.dart';
import 'package:driftlogapp/features/tags/presentation/tags_page.dart';
import 'package:driftlogapp/features/timeline/presentation/timeline_page.dart';
import 'package:driftlogapp/features/trash/presentation/trash_page.dart';
import 'package:go_router/go_router.dart';

/// Every screen and its path. Signed out, all of them lead to sign-in.
GoRouter createRouter(JournalStore store, {String? initialLocation}) {
  String id(GoRouterState s) => s.pathParameters['id']!;

  return GoRouter(
    initialLocation: initialLocation ?? Routes.home,
    refreshListenable: store.session,
    redirect: (_, state) {
      final atSignIn = state.matchedLocation == Routes.signIn;
      if (!store.signedIn) return atSignIn ? null : Routes.signIn;
      return atSignIn ? Routes.home : null;
    },
    routes: [
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
      GoRoute(path: Routes.home, builder: (_, _) => const TimelinePage()),
      GoRoute(
        path: '/tagged/:tag',
        builder: (_, s) => TimelinePage(tag: s.pathParameters['tag']),
      ),
      GoRoute(path: Routes.search, builder: (_, _) => const SearchPage()),
      GoRoute(path: Routes.calendar, builder: (_, _) => const CalendarPage()),
      GoRoute(path: Routes.photos, builder: (_, _) => const PhotosPage()),
      GoRoute(path: Routes.analytics, builder: (_, _) => const AnalyticsPage()),
      GoRoute(path: Routes.people, builder: (_, _) => const PeoplePage()),
      // Before /people/:id, which would match it too. The same goes for
      // /entries/new below.
      GoRoute(
        path: Routes.constellation,
        builder: (_, _) => const ConstellationPage(),
      ),
      GoRoute(path: '/people/:id', builder: (_, s) => PersonPage(id(s))),
      GoRoute(
        path: Routes.storylines,
        builder: (_, _) => const StorylinesPage(),
      ),
      GoRoute(path: '/storylines/:id', builder: (_, s) => StorylinePage(id(s))),
      GoRoute(
        path: '/entries/new',
        builder: (_, s) => EntryEditorPage(
          day: DateTime.tryParse(s.uri.queryParameters['date'] ?? ''),
        ),
      ),
      GoRoute(path: '/entries/:id', builder: (_, s) => EntryPage(id(s))),
      GoRoute(
        path: '/entries/:id/edit',
        builder: (_, s) => EntryEditorPage(entryId: id(s)),
      ),
      GoRoute(
        path: '/entries/:id/history',
        builder: (_, s) => HistoryPage(id(s)),
      ),
      GoRoute(path: Routes.tags, builder: (_, _) => const TagsPage()),
      GoRoute(path: Routes.trash, builder: (_, _) => const TrashPage()),
      GoRoute(
        path: Routes.connections,
        builder: (_, _) => const ConnectionsPage(),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
    ],
  );
}
