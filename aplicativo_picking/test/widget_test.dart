import 'package:flutter_test/flutter_test.dart';
import 'package:aplicativo_picking/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KylyPickingApp());
    expect(find.byType(KylyPickingApp), findsOneWidget);
  });
}
