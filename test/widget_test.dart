import 'package:flutter_test/flutter_test.dart';

import 'package:glutensiz_tarifler/main.dart';

void main() {
  testWidgets('Uygulama başlığı görünüyor', (WidgetTester tester) async {
    await tester.pumpWidget(const GlutensizTariflerApp());
    await tester.pump();

    expect(find.text('Glutensiz Tarifler'), findsOneWidget);
  });
}
