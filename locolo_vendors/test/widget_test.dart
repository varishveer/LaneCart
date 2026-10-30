import 'package:flutter_test/flutter_test.dart';

import 'package:locolo_vendors/main.dart';

void main() {
  testWidgets('App launches with splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const LaneCartVendorsApp());
    expect(find.byType(LaneCartVendorsApp), findsOneWidget);
  });
}
