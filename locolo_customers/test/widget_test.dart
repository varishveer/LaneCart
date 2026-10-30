import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:locolo_customers/core/enquiry/enquiry_store.dart';
import 'package:locolo_customers/core/profile/profile_store.dart';
import 'package:locolo_customers/core/wishlist/wishlist_store.dart';
import 'package:locolo_customers/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfileStore.instance.init();
    await WishlistStore.instance.init();
    await EnquiryStore.instance.init();
  });

  testWidgets('Home screen renders after splash', (WidgetTester tester) async {
    await tester.pumpWidget(const LaneCartCustomersApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pumpAndSettle();

    expect(find.text('Continue without signing in'), findsOneWidget);
    await tester.tap(find.text('Continue without signing in'));
    await tester.pumpAndSettle();

    expect(find.text('Lane Cart'), findsWidgets);
    expect(find.text('Popular picks'), findsOneWidget);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();

    expect(find.text('Browse categories'), findsOneWidget);
    expect(find.text('Explore products by craft'), findsOneWidget);

    await tester.tap(find.text('Enquiry'));
    await tester.pumpAndSettle();

    expect(find.text('Product Enquiry'), findsOneWidget);
    expect(find.text('Your enquiries'), findsOneWidget);
  });
}
