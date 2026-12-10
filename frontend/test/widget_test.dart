import 'package:flutter_test/flutter_test.dart';
import 'package:oms_frontend/main.dart';

void main() {
  testWidgets('renders the OMS app', (WidgetTester tester) async {
    await tester.pumpWidget(const OmsApp());

    expect(find.text('OMS'), findsOneWidget);
  });
}
