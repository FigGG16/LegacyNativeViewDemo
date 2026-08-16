import UIKit
import React

@objc(LegacySpreadsheetView)
final class LegacySpreadsheetView: UIView {
  @objc var data: NSArray = [] {
    didSet { reloadFromReactNative() }
  }

  @objc var config: NSDictionary = [:] {
    didSet { reloadFromReactNative() }
  }

  @objc var onCellPress: RCTBubblingEventBlock?

  private let table = SpreadsheetView()
  private let reuseIdentifier = "LegacySpreadsheetCell"

  override init(frame: CGRect) {
    super.init(frame: frame)
    configureTable()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    configureTable()
  }

  private func configureTable() {
    backgroundColor = .white
    table.dataSource = self
    table.delegate = self
    table.register(
      LegacySpreadsheetCell.self,
      forCellWithReuseIdentifier: reuseIdentifier
    )
    addSubview(table)

    table.snp.makeConstraints { make in
      make.edges.equalToSuperview()
    }

    applyTableConfiguration()
  }

  private func reloadFromReactNative() {
    // React Native normally sets view properties on the main queue. Keeping this
    // dispatch also makes direct/native property updates safe.
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      self.applyTableConfiguration()
      self.table.reloadData()
    }
  }

  private func applyTableConfiguration() {
    table.allowsSelection = boolValue("allowsSelection", default: true)
    table.gridStyle = .solid(
      width: numberValue("gridWidth", default: 1),
      color: colorValue("gridColor", default: UIColor(hex: "#D7DCE5")!)
    )
    table.intercellSpacing = .zero
  }

  private var numberOfRows: Int {
    max(0, integerValue("rowCount", default: data.count))
  }

  private var numberOfColumns: Int {
    let firstRowCount = (data.firstObject as? NSArray)?.count ?? 0
    return max(0, integerValue("columnCount", default: firstRowCount))
  }

  private func value(at indexPath: IndexPath) -> Any? {
    guard indexPath.row >= 0,
          indexPath.row < data.count,
          let row = data[indexPath.row] as? NSArray,
          indexPath.column >= 0,
          indexPath.column < row.count else {
      return nil
    }

    let value = row[indexPath.column]
    return value is NSNull ? nil : value
  }

  private func displayText(for value: Any?) -> String {
    guard let value else { return "" }
    if let string = value as? String { return string }
    if let number = value as? NSNumber {
      if CFGetTypeID(number) == CFBooleanGetTypeID() {
        return number.boolValue ? "true" : "false"
      }
      return number.stringValue
    }
    return String(describing: value)
  }

  private func isHeader(_ indexPath: IndexPath) -> Bool {
    indexPath.row < max(0, integerValue("headerRows", default: 1)) ||
      indexPath.column < max(0, integerValue("headerColumns", default: 0))
  }

  private func sizeFromArray(
    key: String,
    index: Int,
    defaultKey: String,
    fallback: CGFloat
  ) -> CGFloat {
    if let values = config[key] as? NSArray,
       index >= 0,
       index < values.count,
       let value = values[index] as? NSNumber {
      return max(1, CGFloat(value.doubleValue))
    }
    return max(1, numberValue(defaultKey, default: fallback))
  }

  private func integerValue(_ key: String, default fallback: Int) -> Int {
    (config[key] as? NSNumber)?.intValue ?? fallback
  }

  private func numberValue(_ key: String, default fallback: CGFloat) -> CGFloat {
    guard let number = config[key] as? NSNumber else { return fallback }
    return CGFloat(number.doubleValue)
  }

  private func boolValue(_ key: String, default fallback: Bool) -> Bool {
    (config[key] as? NSNumber)?.boolValue ?? fallback
  }

  private func colorValue(_ key: String, default fallback: UIColor) -> UIColor {
    guard let hex = config[key] as? String else { return fallback }
    return UIColor(hex: hex) ?? fallback
  }
}

extension LegacySpreadsheetView: SpreadsheetViewDataSource {
  func numberOfColumns(in spreadsheetView: SpreadsheetView) -> Int {
    numberOfColumns
  }

  func numberOfRows(in spreadsheetView: SpreadsheetView) -> Int {
    numberOfRows
  }

  func spreadsheetView(
    _ spreadsheetView: SpreadsheetView,
    widthForColumn column: Int
  ) -> CGFloat {
    sizeFromArray(
      key: "columnWidths",
      index: column,
      defaultKey: "defaultColumnWidth",
      fallback: 120
    )
  }

  func spreadsheetView(
    _ spreadsheetView: SpreadsheetView,
    heightForRow row: Int
  ) -> CGFloat {
    sizeFromArray(
      key: "rowHeights",
      index: row,
      defaultKey: "defaultRowHeight",
      fallback: 52
    )
  }

  func frozenColumns(in spreadsheetView: SpreadsheetView) -> Int {
    min(numberOfColumns, max(0, integerValue("frozenColumns", default: 0)))
  }

  func frozenRows(in spreadsheetView: SpreadsheetView) -> Int {
    min(numberOfRows, max(0, integerValue("frozenRows", default: 1)))
  }

  func spreadsheetView(
    _ spreadsheetView: SpreadsheetView,
    cellForItemAt indexPath: IndexPath
  ) -> Cell? {
    guard let cell = spreadsheetView.dequeueReusableCell(
      withReuseIdentifier: reuseIdentifier,
      for: indexPath
    ) as? LegacySpreadsheetCell else {
      return nil
    }

    let header = isHeader(indexPath)
    cell.render(
      text: displayText(for: value(at: indexPath)),
      fontSize: numberValue("fontSize", default: 15),
      textColor: colorValue("textColor", default: UIColor(hex: "#172033")!),
      backgroundColor: colorValue(
        header ? "headerBackgroundColor" : "cellBackgroundColor",
        default: UIColor(hex: header ? "#E8EEFF" : "#FFFFFF")!
      ),
      selectedColor: colorValue(
        "selectedBackgroundColor",
        default: UIColor(hex: "#C9D7FF")!
      ),
      isHeader: header
    )
    return cell
  }
}

extension LegacySpreadsheetView: SpreadsheetViewDelegate {
  func spreadsheetView(
    _ spreadsheetView: SpreadsheetView,
    didSelectItemAt indexPath: IndexPath
  ) {
    onCellPress?([
      "row": indexPath.row,
      "column": indexPath.column,
      "value": value(at: indexPath) ?? NSNull(),
    ])
  }
}

private extension UIColor {
  convenience init?(hex: String) {
    var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    if value.hasPrefix("#") { value.removeFirst() }

    guard value.count == 6 || value.count == 8,
          let raw = UInt64(value, radix: 16) else {
      return nil
    }

    let hasAlpha = value.count == 8
    let red = hasAlpha ? (raw >> 24) & 0xFF : (raw >> 16) & 0xFF
    let green = hasAlpha ? (raw >> 16) & 0xFF : (raw >> 8) & 0xFF
    let blue = hasAlpha ? (raw >> 8) & 0xFF : raw & 0xFF
    let alpha = hasAlpha ? raw & 0xFF : 0xFF

    self.init(
      red: CGFloat(red) / 255,
      green: CGFloat(green) / 255,
      blue: CGFloat(blue) / 255,
      alpha: CGFloat(alpha) / 255
    )
  }
}
