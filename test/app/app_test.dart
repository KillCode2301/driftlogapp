import 'package:driftlogapp/app/app.dart';
import 'package:driftlogapp/features/home/presentation/home_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts on the home page', (tester) async {
    await tester.pumpWidget(const DriftlogApp());

    expect(find.byType(HomePage), findsOneWidget);
  });
}
