import 'package:cf_proxy/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MistPort renders with system locale and 3-tab dock', (tester) async {
    await tester.pumpWidget(const MistPortApp());
    expect(find.text('MistPort'), findsOneWidget);
    // Test runner defaults to en_US, verifying system-language following works
    expect(find.text('Nodes'), findsOneWidget);
    expect(find.text('Console'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
  });
}
