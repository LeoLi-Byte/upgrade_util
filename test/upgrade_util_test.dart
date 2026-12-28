import 'package:flutter_test/flutter_test.dart';
import 'package:upgrade_util/upgrade_util.dart';

/// Recording [UpgradeUtilPlatform] fake used to verify facade forwarding.
class _RecordingPlatform extends UpgradeUtilPlatform {
  _RecordingPlatform({this.result = true});

  /// Value returned by [launch].
  final bool result;

  int callCount = 0;
  UpgradeOpenType? type;
  String? packageName;
  String? appleID;

  @override
  Future<bool> launch({required UpgradeOpenType type, String? packageName, String? appleID}) async {
    callCount++;
    this.type = type;
    this.packageName = packageName;
    this.appleID = appleID;
    return result;
  }
}

void main() {
  final UpgradeUtilPlatform initialPlatform = UpgradeUtilPlatform.instance;

  tearDown(() => UpgradeUtilPlatform.instance = initialPlatform);

  test('exposes MethodChannelUpgradeUtil as the default platform', () {
    expect(initialPlatform, isA<MethodChannelUpgradeUtil>());
  });

  test('forwards every argument to the registered platform', () async {
    final _RecordingPlatform platform = _RecordingPlatform();
    UpgradeUtilPlatform.instance = platform;

    final bool result = await UpgradeUtil.launch(
      type: UpgradeOpenType.review,
      packageName: 'com.tencent.xin',
      appleID: '414478124',
    );

    expect(result, isTrue);
    expect(platform.callCount, 1);
    expect(platform.type, UpgradeOpenType.review);
    expect(platform.packageName, 'com.tencent.xin');
    expect(platform.appleID, '414478124');
  });

  test('forwards omitted optional arguments as null and propagates false', () async {
    final _RecordingPlatform platform = _RecordingPlatform(result: false);
    UpgradeUtilPlatform.instance = platform;

    final bool result = await UpgradeUtil.launch(type: UpgradeOpenType.detail);

    expect(result, isFalse);
    expect(platform.callCount, 1);
    expect(platform.type, UpgradeOpenType.detail);
    expect(platform.packageName, isNull);
    expect(platform.appleID, isNull);
  });
}
