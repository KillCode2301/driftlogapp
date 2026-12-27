import 'package:driftlogapp/app/router.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget: hands the journal to every screen and wires up the routes.
class DriftlogApp extends StatefulWidget {
  const DriftlogApp({super.key, this.store, this.initialLocation});

  /// Tests pass their own journal; the app makes one with sample entries.
  final JournalStore? store;
  final String? initialLocation;

  @override
  State<DriftlogApp> createState() => _DriftlogAppState();
}

class _DriftlogAppState extends State<DriftlogApp> {
  late final _store = widget.store ?? JournalStore();
  late final _router = createRouter(
    _store,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JournalScope(
      store: _store,
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: 'Driftlog',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: context.journal.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
