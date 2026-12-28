import Flutter
import UIKit
import XCTest

@testable import upgrade_util

// Unit tests cover UpgradeUtilPlugin method dispatch and launch argument validation.

class RunnerTests: XCTestCase {

  // MARK: - Method dispatch

  /// Unknown methods should return FlutterMethodNotImplemented.
  func testHandle_unknownMethod_returnsNotImplemented() {
    let plugin = UpgradeUtilPlugin()
    let call = FlutterMethodCall(methodName: "unknown", arguments: nil)

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertTrue(result as? NSObject === FlutterMethodNotImplemented)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }

  // MARK: - Launch argument validation

  /// Missing arguments should return INVALID_ARGUMENT.
  func testLaunch_withoutArguments_returnsInvalidArgument() {
    expectLaunchInvalidArgument(arguments: nil)
  }

  /// A missing `url` key should return INVALID_ARGUMENT.
  func testLaunch_missingURL_returnsInvalidArgument() {
    expectLaunchInvalidArgument(arguments: ["other": "value"])
  }

  /// A non-string `url` value should return INVALID_ARGUMENT.
  func testLaunch_urlNotString_returnsInvalidArgument() {
    expectLaunchInvalidArgument(arguments: ["url": 123])
  }

  /// An unparseable URL string (a host containing a space) should return INVALID_ARGUMENT.
  ///
  /// Starting with iOS 17, `URL(string:)` automatically percent-encodes spaces
  /// in the path. This test therefore uses a host containing a space as invalid input.
  func testLaunch_invalidURLString_returnsInvalidArgument() {
    expectLaunchInvalidArgument(arguments: ["url": "http://exam ple.com"])
  }

  /// Verifies that invalid launch arguments return a FlutterError with code INVALID_ARGUMENT.
  private func expectLaunchInvalidArgument(
    arguments: Any?,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let plugin = UpgradeUtilPlugin()
    let call = FlutterMethodCall(methodName: "launch", arguments: arguments)

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      let error = result as? FlutterError
      XCTAssertEqual(error?.code, "INVALID_ARGUMENT", file: file, line: line)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }

  // MARK: - Successful launch calls

  /// A valid URL should launch through UIApplication and return a Bool result.
  ///
  /// The simulator does not provide the App Store, so an `itms-apps` link may
  /// return `false`; the result may be `true` on a physical device. This test
  /// therefore verifies only the result type, not its environment-dependent value.
  func testLaunch_validURL_callbacksWithBoolean() {
    let plugin = UpgradeUtilPlugin()
    let call = FlutterMethodCall(
      methodName: "launch",
      arguments: ["url": "itms-apps://apps.apple.com/app/id000000000"]
    )

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertTrue(result is Bool, "Expected a Bool result, got: \(String(describing: result)).")
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 5)
  }
}
