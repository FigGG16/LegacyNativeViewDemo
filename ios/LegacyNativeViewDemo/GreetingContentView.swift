import UIKit

@objc protocol GreetingContentViewDelegate: AnyObject {
  @objc(greetingContentView:didPressWithCount:)
  func greetingContentView(_ view: GreetingContentView, didPressWithCount count: Int)
}

@objc(GreetingContentView)
final class GreetingContentView: UIView {
  @objc weak var delegate: GreetingContentViewDelegate?

  private let titleLabel = UILabel()
  private let button = UIButton(type: .system)
  private var count = 0

  override init(frame: CGRect) {
    super.init(frame: frame)
    configureView()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    configureView()
  }

  @objc(updateTitle:)
  func update(title: String) {
    titleLabel.text = title
  }

  private func configureView() {
    backgroundColor = UIColor(red: 0.12, green: 0.32, blue: 0.78, alpha: 1)
    layer.cornerRadius = 18

    titleLabel.translatesAutoresizingMaskIntoConstraints = false
    titleLabel.textColor = .white
    titleLabel.font = .systemFont(ofSize: 20, weight: .semibold)
    titleLabel.textAlignment = .center

    button.translatesAutoresizingMaskIntoConstraints = false
    button.setTitle("调用 Swift 方法", for: .normal)
    button.setTitleColor(
      UIColor(red: 0.12, green: 0.32, blue: 0.78, alpha: 1),
      for: .normal
    )
    button.backgroundColor = .white
    button.layer.cornerRadius = 10
    button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
    button.addTarget(self, action: #selector(handlePress), for: .touchUpInside)

    addSubview(titleLabel)
    addSubview(button)

    NSLayoutConstraint.activate([
      titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
      titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
      titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 30),

      button.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 28),
      button.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -28),
      button.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 26),
      button.heightAnchor.constraint(equalToConstant: 46),
    ])
  }

  @objc private func handlePress() {
    count += 1
    button.setTitle("Swift 已调用 \(count) 次", for: .normal)
    delegate?.greetingContentView(self, didPressWithCount: count)
  }
}
