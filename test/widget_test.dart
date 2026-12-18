import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/iwan_app.dart';

void main() {
  testWidgets('Iwan app shell shows today screen and navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const IwanApp());
    await tester.pumpAndSettle();

    expect(find.text('إيوان'), findsWidgets);
    expect(find.text('اليوم'), findsWidgets);
    expect(find.text('القضاء'), findsWidgets);
    expect(find.text('الصلاة التالية'), findsOneWidget);
    expect(find.text('صلّيت'), findsWidgets);
  });
}
