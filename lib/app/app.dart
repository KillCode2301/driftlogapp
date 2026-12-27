import 'dart:async';

import 'package:driftlogapp/app/router.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/app_theme.dart';
import 'package:driftlogapp/core/widgets/overlays.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget: hands the journal to every screen, wires up the routes and
/// tells the person when something goes wrong in the background.
class DriftlogApp extends StatefulWidget {
  const DriftlogApp({super.key, required this.store, this.initialLocation});

  final JournalStore store;
  final String? initialLocation;

  @override
  State<DriftlogApp> createState() => _DriftlogAppState();
}

class _DriftlogAppState extends State<DriftlogApp> {
  late final _router = createRouter(
    widget.store,
    initialLocation: widget.initialLocation,
  );
  late final StreamSubscription<String> _problems;

  @override
  void initState() {
    super.initState();
    _problems = widget.store.problems.listen(_tell);
  }

  Future<void> _tell(String problem) async {
    // The first screen may not be there yet, or be about to change.
    await WidgetsBinding.instance.endOfFrame;
    final overlay = _router.routerDelegate.navigatorKey.currentState?.overlay;
    if (overlay != null) showToastOn(overlay, problem, long: true);
  }

  @override
  void dispose() {
    unawaited(_problems.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JournalScope(
      store: widget.store,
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
