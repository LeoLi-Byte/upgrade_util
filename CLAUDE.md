# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

`upgrade_util` is a Flutter plugin (published to pub.dev) for in-app updates: redirecting users to app stores, previewing reviews, and writing reviews. Supports Android and iOS.

**Current API:** `UpgradeUtil.launch({required UpgradeOpenType type, String? packageName, String? appleID})` returns `Future<bool>` (whether the jump was successfully initiated). `UpgradeOpenType` (`lib/src/enum.dart`) has three targets: `detail` (store detail page), `reviews` (review list — iOS only), `review` (write-review page). On Android the review deep link only exists for some markets (OPPO, vivo, Honor) and falls back to the detail page elsewhere.

The `## 4.0.0` changelog entry records the migration from the removed historical API (`UpgradeUtil.openStore`, `UpgradeOption`, `AndroidBrand`, …); entries for 3.x and older releases describe that removed API. The READMEs (`README.md` / `README-ZH.md`) document the current `launch` API — keep both in sync with each other and with `lib/` when the API changes.

## Commands

Run from the package root unless noted otherwise:

```bash
flutter pub get
flutter analyze                          # strict lints; run after Dart changes
dart format lib test example/lib example/test example/integration_test
flutter test                             # all plugin Dart tests
flutter test test/upgrade_util_test.dart # single test file
flutter test test/upgrade_util_method_channel_test.dart --plain-name 'launch review'

# Example app; fetch its own dependencies first
(cd example && flutter pub get)
(cd example && flutter test)             # example widget tests
(cd example && flutter test integration_test) # integration test on a connected device
(cd example && flutter run)
(cd example && flutter build apk --debug)

# Android native tests (the plugin has no gradlew at its own root)
(cd example/android && ./gradlew :upgrade_util:testDebugUnitTest)
(cd example/android && ./gradlew :upgrade_util:testDebugUnitTest --tests 'org.leoli.plugin.upgrade_util.UpgradeUtilPluginTest')
# iOS: example/ios/RunnerTests (XCTest) — run from Xcode's test navigator or xcodebuild
```

## Release Process

Pushing a version tag (`X.Y.Z`) triggers `.github/workflows/release.yml`, which extracts the matching `## X.Y.Z` section from `CHANGELOG.md` and creates a GitHub Release. When releasing:

- Add an English `## X.Y.Z` section to `CHANGELOG.md`.
- Update the release version in `pubspec.yaml`, `android/build.gradle.kts`, and `ios/upgrade_util.podspec`. Recent releases also update `example/pubspec.yaml`, whose version includes the example app's build number (`X.Y.Z+N`).
- Tag the release after those changes are committed.

## Architecture

Standard Flutter plugin platform-interface pattern, organized as `part` files:

- `lib/upgrade_util.dart` — public entrypoint; exports the interface library and `src/enum.dart`.
- `lib/interface/upgrade_util.dart` — the `library` directive; declares `part` files and the public `UpgradeUtil` facade class that delegates to `UpgradeUtilPlatform.instance`.
- `lib/interface/upgrade_util_platform_interface.dart` — `UpgradeUtilPlatform` (extends `PlatformInterface` with token verification); new platform implementations extend this.
- `lib/interface/upgrade_util_method_channel.dart` — `MethodChannelUpgradeUtil`, the default implementation, using channel name `upgrade_util`.

**Method routing is asymmetric per platform** — `MethodChannelUpgradeUtil.launch` branches on `defaultTargetPlatform`:

- **Android**: maps the type to one of two native methods, `launchDetail` or `launchReview` (`reviews` throws `UnsupportedError` before any channel call). A null `packageName` is resolved natively to the host app's package. `review` tries the market's review URI and falls back to `launchDetail` when no review URI exists or opening it fails.
- **iOS**: builds the `itms-apps://` URL in Dart (detail / reviews / write-review) and calls the single native method `launch` with that URL. A missing or empty `appleID` throws `ArgumentError`; the native side pre-checks `canOpenURL`, opens the URL, and returns the system callback's success flag.
- Other platforms throw `UnsupportedError`. Errors from the async-facing `launch` API are delivered through its `Future`, and a null native result is normalized to `false`.

Native sides:

- **Android** (Kotlin, `android/src/main/kotlin/org/leoli/plugin/upgrade_util/`):
  - `UpgradeUtilPlugin.kt` — method dispatch, Activity lifecycle, Intent launching.
  - `AppMarkets.kt` — registry of vendor app markets (Huawei, Honor, Xiaomi, OPPO ×2, vivo, Meizu, Samsung): package names, per-market detail-page and review deep-link templates, and install detection. `allMarketPackages` is ordered — the first installed market wins. Constraints baked in here:
    - `findFirstInstalledPackage` stops at the first match. The result is cached in a `lazy` property on purpose: installed-app lists are personal data, so detection is deferred until the user triggers a jump and uses per-package `getPackageInfo` rather than `getInstalledPackages` (privacy-compliance requirement for store review).
    - OPPO markets silently fail on implicit intents — they must be launched via `startActivityForResult` when an Activity is attached (see `startForResultPackages`).
    - Honor's `market://comment` review link requires a minimum market versionCode (`HONOR_COMMENT_MIN_VERSION_CODE`).
    - `openUri` calls `resolveActivity` before launching and treats the emulator's `com.android.fallback` component as no handler. The manifest's package `<queries>` make known markets visible; the generic `market` intent query is also required for unlisted markets during this preflight.
    - Adding a market means adding its package name to **both** `AppMarkets` and the `<queries>` block in `android/src/main/AndroidManifest.xml` (Android 11+ package visibility), or install detection will never see it.
  - Build config in `android/build.gradle.kts`: AGP 8.11.1, Kotlin 2.2.20, Java 17 toolchain, compileSdk 36, minSdk 24.
- **iOS** (Swift, `ios/upgrade_util/Sources/upgrade_util/UpgradeUtilPlugin.swift`): thin — one `launch` method that opens the URL it receives and returns the system callback's success flag. Distributed both as a Swift Package (`ios/upgrade_util/Package.swift`, iOS 15+) and via CocoaPods (`ios/upgrade_util.podspec`, iOS 15+) — keep both manifests in sync when adding sources/resources. The privacy manifest (`PrivacyInfo.xcprivacy`) is bundled through both the podspec `resource_bundles` and the SPM `Package.swift` `.process` resource declaration.

Adding a channel method requires coordinated changes to the `UpgradeUtil` facade, `UpgradeUtilPlatform` (throwing `UnimplementedError` by default), `MethodChannelUpgradeUtil`, and the Android and iOS method handlers/native implementations. Keep the channel argument and result shapes aligned, update tests on both sides, and update both READMEs when the public API changes.

## Code Style

`analysis_options.yaml` is unusually strict (mirrors flutter/flutter repo conventions): `strict-casts`, `strict-inference`, roughly 90 lint rules including `always_specify_types`, `prefer_single_quotes`, `require_trailing_commas`, and `unawaited_futures`. Formatter page width is 120. The example includes the root analysis options, and `flutter analyze` should pass before considering a Dart change complete.

Keep code and configuration comments in natural English. Source files carry `@Describe` / `@Author` / `@Date` header comment blocks — preserve them when editing or reformatting comments.
