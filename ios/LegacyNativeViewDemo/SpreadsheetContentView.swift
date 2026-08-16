import UIKit

@objc protocol SpreadsheetContentViewDelegate: AnyObject {
  @objc(spreadsheetContentView:didPressRow:column:value:valueType:)
  func spreadsheetContentView(
    _ spreadsheetContentView: SpreadsheetContentView,
    didPressRow row: Int,
    column: Int,
    value: String,
    valueType: String
  )
}

@objc(SpreadsheetContentView)
final class SpreadsheetContentView: UIView {
  @objc weak var delegate: SpreadsheetContentViewDelegate?

  private var data: NSArray = []
  private var config: NSDictionary = [:]
  private let table = SpreadsheetView()
  private let reuseIdentifier = "SpreadsheetCell"
  private var reloadPending = false
  private var hasCompletedInitialReload = false

  override init(frame: CGRect) {
    super.init(frame: frame)
    configureTable()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    configureTable()
  }

  @objc(updateWithData:config:)
  func update(data: NSArray, config: NSDictionary) {
    let applyUpdate = { [weak self] in
      guard let self else { return }
      self.data = data
      self.config = config
      self.applyTableConfiguration()
      self.reloadPending = true
      self.setNeedsLayout()
    }

    if Thread.isMainThread {
      applyUpdate()
    } else {
      DispatchQueue.main.async(execute: applyUpdate)
    }
  }

  override func layoutSubviews() {
    super.layoutSubviews()

    guard reloadPending,
          bounds.width > 0,
          bounds.height > 0,
          table.bounds.width > 0,
          table.bounds.height > 0 else {
      return
    }

    reloadPending = false
    table.reloadData()

    // Fabric can deliver props before the native view has its final frame.
    // Reloading at that point may leave SpreadsheetView clamped to its
    // right-most horizontal offset once Auto Layout supplies the real size.
    if !hasCompletedInitialReload {
      hasCompletedInitialReload = true
      table.contentOffset = .zero
    }
  }

  private func configureTable() {
    backgroundColor = .white
    table.dataSource = self
    table.delegate = self
    table.register(
      SpreadsheetCell.self,
      forCellWithReuseIdentifier: reuseIdentifier
    )
    addSubview(table)

    table.snp.makeConstraints { make in
      make.edges.equalToSuperview()
    }

    applyTableConfiguration()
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

  private func cellInfo(at indexPath: IndexPath) -> (value: String, type: String) {
    guard indexPath.row >= 0,
          indexPath.row < data.count,
          let row = data[indexPath.row] as? NSArray,
          indexPath.column >= 0,
          indexPath.column < row.count,
          let cell = row[indexPath.column] as? NSDictionary else {
      return ("", "null")
    }

    return (
      cell["value"] as? String ?? "",
      cell["valueType"] as? String ?? "string"
    )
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

extension SpreadsheetContentView: SpreadsheetViewDataSource {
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
    ) as? SpreadsheetCell else {
      return nil
    }

    let header = isHeader(indexPath)
    cell.render(
      text: cellInfo(at: indexPath).value,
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

extension SpreadsheetContentView: SpreadsheetViewDelegate {
  func spreadsheetView(
    _ spreadsheetView: SpreadsheetView,
    didSelectItemAt indexPath: IndexPath
  ) {
    let cell = cellInfo(at: indexPath)
    delegate?.spreadsheetContentView(
      self,
      didPressRow: indexPath.row,
      column: indexPath.column,
      value: cell.value,
      valueType: cell.type
    )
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
