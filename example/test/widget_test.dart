import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:upgrade_util_example/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('upgrade_util');
  const String targetPackage = 'com.tencent.mm';

  /// Installs a mock channel handler that records calls into [log].
  void mockChannel(List<MethodCall> log, {Object? result = true}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      MethodCall methodCall,
    ) async {
      log.add(methodCall);
      return result;
    });
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  testWidgets('renders the initial message and the Android-visible actions', (WidgetTester tester) async {
    mockChannel(<MethodCall>[]);

    await tester.pumpWidget(const MyApp());

    expect(find.text('详情页'), findsOneWidget);
    expect(find.text('写评论'), findsOneWidget);
    // The review-list action is iOS-only, and the Dart VM test host is not iOS.
    expect(find.text('评论列表页'), findsNothing);
  });

  testWidgets('tapping detail forwards the WeChat package and shows success', (WidgetTester tester) async {
    final List<MethodCall> log = <MethodCall>[];
    mockChannel(log);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('详情页'));
    await tester.pump();

    expect(log, hasLength(1));
    expect(log.single.method, 'launchDetail');
    expect(log.single.arguments, <String, String?>{'packageName': targetPackage});
    expect(find.text('已打开微信详情页'), findsOneWidget);
  });

  testWidgets('tapping review shows a failure message when the launch returns false', (WidgetTester tester) async {
    final List<MethodCall> log = <MethodCall>[];
    mockChannel(log, result: false);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('写评论'));
    await tester.pump();

    expect(log, hasLength(1));
    expect(log.single.method, 'launchReview');
    expect(find.text('未能打开微信写评论页'), findsOneWidget);
  });
}
