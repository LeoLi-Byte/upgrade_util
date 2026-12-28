part of 'upgrade_util.dart';

/// An implementation of [UpgradeUtilPlatform] that uses method channels.
class MethodChannelUpgradeUtil extends UpgradeUtilPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final MethodChannel methodChannel = const MethodChannel('upgrade_util');

  @override
  Future<bool> launch({required UpgradeOpenType type, String? packageName, String? appleID}) async {
    return switch (defaultTargetPlatform) {
      .android => _launchOnAndroid(type: type, packageName: packageName),
      .iOS => _launchAppStore(type: type, id: appleID),
      _ => throw UnsupportedError(
        'Opening the ${type.name} page is not supported on $defaultTargetPlatform. '
        'Only ${type == .reviews ? 'iOS is' : 'Android and iOS are'} currently supported by upgrade_util.',
      ),
    };
  }

  /// Android: invokes the native method for the selected market page.
  ///
  /// [UpgradeOpenType.detail] and [UpgradeOpenType.review] map to the native
  /// methods `launchDetail` and `launchReview`, respectively.
  /// [UpgradeOpenType.reviews] is supported only on iOS.
  Future<bool> _launchOnAndroid({required UpgradeOpenType type, String? packageName}) {
    final String method = switch (type) {
      .detail => 'launchDetail',
      .reviews => throw UnsupportedError(
        'Opening the ${type.name} page is not supported on Android. '
        '${UpgradeOpenType.reviews.name} is only supported on iOS.',
      ),
      .review => 'launchReview',
    };
    return _invoke(method, <String, String?>{'packageName': packageName});
  }

  /// iOS: builds the App Store URL for [type] and opens it through the native channel.
  ///
  /// [id] is the app's Apple ID, which is available under **App Information**
  /// in App Store Connect. It is required on iOS.
  Future<bool> _launchAppStore({required UpgradeOpenType type, String? id}) {
    if (id == null || id.isEmpty) throw ArgumentError.value(id, 'id', 'The Apple ID is required on iOS.');

    final String url = switch (type) {
      .detail => 'apps.apple.com/app/id$id',
      .reviews => 'itunes.apple.com/WebObjects/MZStore.woa/wa/viewContentsUserReviews?id=$id&type=Purple+Software',
      .review => 'apps.apple.com/app/id$id?action=write-review',
    };
    return _invoke('launch', <String, String>{'url': 'itms-apps://$url'});
  }

  /// Invokes the native [method] through the channel.
  ///
  /// A null response from the native side is treated as `false`.
  Future<bool> _invoke(String method, Map<String, Object?> arguments) {
    return methodChannel.invokeMethod<bool>(method, arguments).then((bool? result) => result ?? false);
  }
}
