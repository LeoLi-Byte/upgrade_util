part of 'upgrade_util.dart';

/// The platform interface for upgrade_util.
///
/// Platform implementations should extend (rather than implement) this class
/// so that new methods can be added without breaking existing implementations.
/// When registering an implementation, assign it to [UpgradeUtilPlatform.instance].
abstract class UpgradeUtilPlatform extends PlatformInterface {
  /// Constructs an [UpgradeUtilPlatform].
  UpgradeUtilPlatform() : super(token: _token);

  static final Object _token = Object();

  static UpgradeUtilPlatform _instance = MethodChannelUpgradeUtil();

  /// The default instance of [UpgradeUtilPlatform] to use.
  ///
  /// Defaults to [MethodChannelUpgradeUtil].
  static UpgradeUtilPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [UpgradeUtilPlatform] when
  /// they register themselves.
  static set instance(UpgradeUtilPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// {@template upgrade.util.launch}
  /// Opens an app store page.
  ///
  /// [type] is the target page type; see [UpgradeOpenType].
  ///
  /// [packageName] is the target app's package name and is optional. On
  /// Android, it defaults to the current app's package name. iOS ignores it.
  ///
  /// [appleID] is the app's Apple ID. It is required on iOS and ignored on
  /// Android. To find it, open App Store Connect
  /// (https://appstoreconnect.apple.com), select your app from **My Apps**,
  /// and look for **Apple ID** in **App Information**. You can also use the
  /// numeric segment after `id` in an App Store URL such as
  /// `https://apps.apple.com/app/id<AppleID>`.
  ///
  /// Returns `true` if the launch request was initiated successfully. On iOS,
  /// this value comes from the system completion handler. On Android, it
  /// indicates whether the target page could be opened. It does not reflect
  /// any actions the user takes after opening the store.
  /// {@endtemplate}
  Future<bool> launch({required UpgradeOpenType type, String? packageName, String? appleID}) {
    throw UnimplementedError('launch() has not been implemented.');
  }
}
