import 'package:flutter_test/flutter_test.dart';

import 'package:oms_frontend/main.dart';

void main() {
  testWidgets('displays the Hello World message', (WidgetTester tester) async {
    await tester.pumpWidget(const HelloWorldApp());

    expect(find.text('Hello, World!'), findsOneWidget);
  });
}
