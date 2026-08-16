import UIKit

final class LegacySpreadsheetCell: Cell {
  let titleLabel = UILabel()

  override init(frame: CGRect) {
    super.init(frame: frame)
    configureLayout()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    configureLayout()
  }

  private func configureLayout() {
    titleLabel.numberOfLines = 2
    titleLabel.textAlignment = .center
    titleLabel.adjustsFontSizeToFitWidth = true
    titleLabel.minimumScaleFactor = 0.75
    contentView.addSubview(titleLabel)

    // SnapKit is compiled into the same target as this demo.
    titleLabel.snp.makeConstraints { make in
      make.edges.equalToSuperview().inset(8)
    }
  }

  func render(
    text: String,
    fontSize: CGFloat,
    textColor: UIColor,
    backgroundColor: UIColor,
    selectedColor: UIColor,
    isHeader: Bool
  ) {
    titleLabel.text = text
    titleLabel.textColor = textColor
    titleLabel.font = .systemFont(
      ofSize: fontSize,
      weight: isHeader ? .semibold : .regular
    )

    let normalBackground = UIView()
    normalBackground.backgroundColor = backgroundColor
    backgroundView = normalBackground

    let selectedBackground = UIView()
    selectedBackground.backgroundColor = selectedColor
    selectedBackgroundView = selectedBackground
  }

  override func prepareForReuse() {
    super.prepareForReuse()
    titleLabel.text = nil
  }
}
