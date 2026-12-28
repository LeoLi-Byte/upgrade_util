import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:upgrade_util_example/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('example app renders the store entry buttons', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('详情页'), findsOneWidget);
    expect(find.text('写评论'), findsOneWidget);

    // The review list button is shown only on iOS.
    expect(find.text('评论列表页'), Platform.isIOS ? findsOneWidget : findsNothing);
  });
}
