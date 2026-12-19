import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/features/order/presentation/order_details_history/view/screen/order_details_history_screen.dart';

void main() {
  group('OrderDetailsHistoryScreen', () {
    testWidgets('renders an empty scaffold', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: OrderDetailsHistoryScreen()),
      );

      expect(find.byType(OrderDetailsHistoryScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });
}
