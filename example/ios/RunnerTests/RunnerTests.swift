import Flutter
import UIKit
import XCTest

@testable import upgrade_util

/// Unit tests for the plugin's `launch` argument handling and result callbacks.
///
/// These tests stay on the method-channel boundary. The actual `UIApplication.open`
/// hand-off is environment-dependent (simulator versus device), so successful-launch
/// coverage asserts only the callback's result type.
final class RunnerTests: XCTestCase {

  // MARK: - Launch argument validation

  /// Every invalid `arguments` shape must complete with an `INVALID_ARGUMENT` error.
  func testLaunch_invalidArguments_allReturnInvalidArgument() {
    let invalidArguments: [Any?] = [
      nil,
      ["unexpected": "value"],
      ["url": 123],
      // A host containing a space cannot be parsed as a URL on every iOS version.
      ["url": "http://exam ple.com"],
    ]

    for (index, arguments) in invalidArguments.enumerated() {
      let call = FlutterMethodCall(methodName: "launch", arguments: arguments)
      expectResult(for: call, description: "invalid arguments at index \(index)") { result in
        let error = result as? FlutterError
        XCTAssertEqual(error?.code, "INVALID_ARGUMENT", "Unexpected result at index \(index): \(String(describing: result))")
      }
    }
  }

  /// A syntactically valid URL that no installed app handles must resolve to `false`.
  func testLaunch_unhandledScheme_returnsFalse() {
    let call = FlutterMethodCall(
      methodName: "launch",
      arguments: ["url": "upgrade-util-tests://unhandled-target"]
    )

    expectResult(for: call, timeout: 5) { result in
      XCTAssertEqual(result as? Bool, false)
    }
  }

  /// A parseable App Store URL always completes with a Boolean on the channel boundary.
  ///
  /// The concrete value is environment-dependent: the simulator may report `false`
  /// because no App Store is available, while a device may open the URL and callback `true`.
  func testLaunch_appStoreURL_callbacksWithBoolean() {
    let call = FlutterMethodCall(
      methodName: "launch",
      arguments: ["url": "itms-apps://apps.apple.com/app/id000000000"]
    )

    expectResult(for: call, timeout: 5) { result in
      XCTAssertTrue(result is Bool, "Expected a Bool result, got: \(String(describing: result))")
    }
  }

  // MARK: - Helpers

  /// Dispatches [call] to a fresh plugin instance and waits for its channel result.
  private func expectResult(
    for call: FlutterMethodCall,
    description: String = "plugin result",
    timeout: TimeInterval = 2,
    file: StaticString = #filePath,
    line: UInt = #line,
    verify: @escaping (Any?) -> Void
  ) {
    let plugin = UpgradeUtilPlugin()
    let expectation = expectation(description: description)

    plugin.handle(call) { result in
      verify(result)
      expectation.fulfill()
    }

    waitForExpectations(timeout: timeout) { error in
      guard error == nil else {
        XCTFail("Timed out waiting for \(call.method) result: \(String(describing: error))", file: file, line: line)
        return
      }
    }
  }
}
