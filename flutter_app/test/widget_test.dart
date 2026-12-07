import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbanheatai/main.dart';

void main() {
  testWidgets('UrbanHeatApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const UrbanHeatApp());
    await tester.pump();
    expect(find.text('UrbanHeat'), findsOneWidget);
  });
}
