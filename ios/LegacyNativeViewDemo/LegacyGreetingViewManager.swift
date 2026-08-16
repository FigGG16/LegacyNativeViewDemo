import UIKit
import React

@objc(LegacyGreetingViewManager)
final class LegacyGreetingViewManager: RCTViewManager {
  override static func requiresMainQueueSetup() -> Bool {
    true
  }

  override func view() -> UIView! {
    LegacyGreetingView()
  }
}
