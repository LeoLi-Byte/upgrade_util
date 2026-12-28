import 'package:flutter_test/flutter_test.dart';
import 'package:upgrade_util/upgrade_util.dart';

/// Fake implementation that records the arguments passed to [launch].
class _FakeUpgradeUtilPlatform extends UpgradeUtilPlatform {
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
    return true;
  }
}

/// Implementation that does not override [launch], used to verify the base behavior.
class _UnimplementedUpgradeUtilPlatform extends UpgradeUtilPlatform {}

void main() {
  final UpgradeUtilPlatform initialPlatform = UpgradeUtilPlatform.instance;

  tearDown(() => UpgradeUtilPlatform.instance = initialPlatform);

  test('$MethodChannelUpgradeUtil is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelUpgradeUtil>());
  });

  test('launch throws UnimplementedError by default', () {
    expect(() => _UnimplementedUpgradeUtilPlatform().launch(type: UpgradeOpenType.detail), throwsUnimplementedError);
  });

  test('UpgradeUtil.launch delegates to UpgradeUtilPlatform.instance', () async {
    final _FakeUpgradeUtilPlatform fake = _FakeUpgradeUtilPlatform();
    UpgradeUtilPlatform.instance = fake;

    final bool result = await UpgradeUtil.launch(type: .review, packageName: 'com.tencent.xin', appleID: '414478124');

    expect(result, isTrue);
    expect(fake.callCount, 1);
    expect(fake.type, UpgradeOpenType.review);
    expect(fake.packageName, 'com.tencent.xin');
    expect(fake.appleID, '414478124');
  });

  test('UpgradeUtil.launch forwards omitted optional arguments as null', () async {
    final _FakeUpgradeUtilPlatform fake = _FakeUpgradeUtilPlatform();
    UpgradeUtilPlatform.instance = fake;

    await UpgradeUtil.launch(type: .detail);

    expect(fake.callCount, 1);
    expect(fake.type, UpgradeOpenType.detail);
    expect(fake.packageName, isNull);
    expect(fake.appleID, isNull);
  });
}
