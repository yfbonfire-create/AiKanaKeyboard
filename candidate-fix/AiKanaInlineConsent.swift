import UIKit

/// Plain subview: never presents a controller/window or takes text-input focus.
final class AiKanaInlineConsent: UIView {
    init(title: String, message: String, primaryTitle: String?, primaryID: String,
         onPrimary: (() -> Void)?, onClose: @escaping () -> Void) {
        super.init(frame: .zero)
        accessibilityIdentifier = "googleInlinePanel"
        accessibilityViewIsModal = true
        backgroundColor = UIColor(red: 0.09, green: 0.10, blue: 0.13, alpha: 1)
        layer.cornerRadius = 10
        let heading = UILabel()
        heading.text = title
        heading.font = .boldSystemFont(ofSize: 17)
        heading.textColor = .white
        heading.numberOfLines = 2
        let scroll = UIScrollView()
        let body = UILabel()
        body.text = message
        body.font = .systemFont(ofSize: 14)
        body.textColor = .white
        body.numberOfLines = 0
        body.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(body)
        NSLayoutConstraint.activate([
            body.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            body.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            body.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            body.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
        ])
        let buttons = UIStackView()
        buttons.axis = .horizontal
        buttons.distribution = .fillEqually
        buttons.spacing = 8
        let close = UIButton(type: .system)
        close.setTitle(primaryTitle == nil ? "閉じる" : "キャンセル", for: .normal)
        close.accessibilityIdentifier = "googlePanelCancel"
        close.addAction(UIAction { _ in onClose() }, for: .touchUpInside)
        buttons.addArrangedSubview(close)
        if let primaryTitle, let onPrimary {
            let action = UIButton(type: .system)
            action.setTitle(primaryTitle, for: .normal)
            action.accessibilityIdentifier = primaryID
            action.addAction(UIAction { _ in onPrimary() }, for: .touchUpInside)
            buttons.addArrangedSubview(action)
        }
        for case let button as UIButton in buttons.arrangedSubviews {
            button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.setTitleColor(.white, for: .normal)
            button.backgroundColor = .systemBlue
            button.layer.cornerRadius = 7
        }
        buttons.heightAnchor.constraint(equalToConstant: 40).isActive = true
        let column = UIStackView(arrangedSubviews: [heading, scroll, buttons])
        column.axis = .vertical
        column.spacing = 8
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            column.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            column.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            column.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }
}
