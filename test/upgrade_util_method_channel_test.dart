import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upgrade_util/upgrade_util.dart';

/// Records and scripts the mock native handler behind [MethodChannel].
class _ChannelSpy {
  _ChannelSpy(this.channel);

  final MethodChannel channel;
  final List<MethodCall> calls = <MethodCall>[];

  /// Value returned by the mocked native handler.
  Object? result = true;

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call);
    return result;
  }

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, _handle);
  }

  void reset() {
    calls.clear();
    result = true;
  }

  void uninstall() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final MethodChannelUpgradeUtil platform = MethodChannelUpgradeUtil();
  const MethodChannel channel = MethodChannel('upgrade_util');
  final _ChannelSpy spy = _ChannelSpy(channel);

  /// WeChat's Apple ID, used as a representative valid identifier.
  const String appleID = '414478124';

  setUp(() {
    spy
      ..reset()
      ..install();
  });

  tearDown(() {
    spy.uninstall();
    debugDefaultTargetPlatformOverride = null;
  });

  group('iOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);

    test('builds the detail, review-list, and write-review URLs', () async {
      await platform.launch(type: UpgradeOpenType.detail, appleID: appleID);
      await platform.launch(type: UpgradeOpenType.reviews, appleID: appleID);
      await platform.launch(type: UpgradeOpenType.review, appleID: appleID);

      expect(spy.calls.map((MethodCall call) => call.arguments), <Map<String, String>>[
        <String, String>{'url': 'itms-apps://apps.apple.com/app/id$appleID'},
        <String, String>{
          'url':
              'itms-apps://itunes.apple.com/WebObjects/MZStore.woa/wa/viewContentsUserReviews'
              '?id=$appleID&type=Purple+Software',
        },
        <String, String>{'url': 'itms-apps://apps.apple.com/app/id$appleID?action=write-review'},
      ]);
    });

    test('ignores packageName because iOS uses only appleID', () async {
      await platform.launch(type: UpgradeOpenType.detail, packageName: 'com.tencent.xin', appleID: appleID);

      expect(spy.calls.single.arguments, <String, String>{'url': 'itms-apps://apps.apple.com/app/id$appleID'});
    });

    test('maps false and null native results to false', () async {
      spy.result = false;
      expect(await platform.launch(type: UpgradeOpenType.detail, appleID: appleID), isFalse);

      spy.result = null;
      expect(await platform.launch(type: UpgradeOpenType.detail, appleID: appleID), isFalse);
    });

    test('throws ArgumentError and skips the channel when appleID is missing or empty', () async {
      await expectLater(platform.launch(type: UpgradeOpenType.detail), throwsArgumentError);
      await expectLater(platform.launch(type: UpgradeOpenType.detail, appleID: ''), throwsArgumentError);

      expect(spy.calls, isEmpty);
    });
  });

  group('Android', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    test('routes detail and review with a null packageName by default', () async {
      await platform.launch(type: UpgradeOpenType.detail);
      await platform.launch(type: UpgradeOpenType.review);

      expect(spy.calls[0].method, 'launchDetail');
      expect(spy.calls[1].method, 'launchReview');
      expect(spy.calls[0].arguments, <String, String?>{'packageName': null});
      expect(spy.calls[1].arguments, <String, String?>{'packageName': null});
    });

    test('forwards packageName to both Android methods', () async {
      await platform.launch(type: UpgradeOpenType.detail, packageName: 'com.example.app');
      await platform.launch(type: UpgradeOpenType.review, packageName: 'com.example.app');

      expect(spy.calls[0].arguments, <String, String?>{'packageName': 'com.example.app'});
      expect(spy.calls[1].arguments, <String, String?>{'packageName': 'com.example.app'});
    });

    test('returns false when the native launch fails', () async {
      spy.result = false;

      await expectLater(platform.launch(type: UpgradeOpenType.review), completion(isFalse));
      expect(spy.calls.single.method, 'launchReview');
    });
  });
}
