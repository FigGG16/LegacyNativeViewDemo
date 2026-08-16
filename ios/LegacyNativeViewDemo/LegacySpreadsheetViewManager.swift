import UIKit
import React

@objc(LegacySpreadsheetViewManager)
final class LegacySpreadsheetViewManager: RCTViewManager {
  override static func requiresMainQueueSetup() -> Bool {
    true
  }

  override func view() -> UIView! {
    LegacySpreadsheetView()
  }
}
