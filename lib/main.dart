import 'package:driftlogapp/app/app.dart';
import 'package:driftlogapp/app/open_journal.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DriftlogApp(store: await openJournal()));
}
