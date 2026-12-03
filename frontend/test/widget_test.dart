import 'package:flutter_test/flutter_test.dart';
import 'package:crm_call_log_app/main.dart';

void main() {
  testWidgets('CRM app builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CrmCallLogApp());
    expect(find.byType(CrmCallLogApp), findsOneWidget);
  });
}
