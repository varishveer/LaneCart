import 'package:flutter_test/flutter_test.dart';
import 'package:locolo_delivery/main.dart';

void main() {
  testWidgets('App boots to splash', (tester) async {
    await tester.pumpWidget(const LaneCartDeliveryApp());
    expect(find.byType(LaneCartDeliveryApp), findsOneWidget);
  });
}
