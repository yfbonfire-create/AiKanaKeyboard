import UIKit

/// Compact, accessible candidate shelf with two synonym lanes and one conversion lane.
/// In folded mode the full set of candidates becomes a vertically scrollable grid.
final class AiKanaCandidateShelf: UIView {
    var onSelect: ((String) -> Void)?
    var onCollapseChange: ((Bool) -> Void)?
    private(set) var isCollapsed = false

    private let lanes: [UIStackView] = (0..<3).map { _ in UIStackView() }
    private let rows: [UIScrollView] = (0..<3).map { _ in UIScrollView() }
    private let expandedScroll = UIScrollView()
    private let expandedStack = UIStackView()
    private let toggleButton = UIButton(type: .system)
    private let versionLabel = UILabel()
    private let reopenButton = UIButton(type: .system)
    private var fullNormal: [String] = []
    private var fullSynonyms: [String] = []
    private var selected: String?
    private let compactColor = UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.09, green: 0.10, blue: 0.13, alpha: 1)
        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 3
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            column.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            column.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            column.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1)
        ])

        // Identify the active keyboard extension build when testing sideloaded IPAs.
        let header = UIStackView()
        header.axis = .horizontal
        header.alignment = .center
        versionLabel.text = "AiKana 2.6"
        versionLabel.textColor = UIColor(white: 0.55, alpha: 1)
        versionLabel.font = .systemFont(ofSize: 9)
        versionLabel.setContentHuggingPriority(.required, for: .horizontal)
        header.addArrangedSubview(versionLabel)
        header.addArrangedSubview(toggleButton)
        toggleButton.setTitle("⌄", for: .normal)
        toggleButton.tintColor = .systemBlue
        toggleButton.titleLabel?.font = .boldSystemFont(ofSize: 17)
        toggleButton.heightAnchor.constraint(equalToConstant: 18).isActive = true
        toggleButton.addTarget(self, action: #selector(toggle), for: .touchUpInside)
        toggleButton.accessibilityLabel = "キーボードをたたむ"
        column.addArrangedSubview(header)

        for index in 0..<3 {
            let horizontal = UIStackView()
            horizontal.axis = .horizontal
            horizontal.spacing = 2
            let label = UILabel()
            label.text = index == 0 ? "類語" : (index == 1 ? "言換" : "変換")
            label.font = .systemFont(ofSize: 11, weight: .medium)
            label.textColor = UIColor(red: 0.55, green: 0.76, blue: 1, alpha: 1)
            label.textAlignment = .center
            label.widthAnchor.constraint(equalToConstant: 30).isActive = true
            horizontal.addArrangedSubview(label)
            let scroll = rows[index]
            scroll.showsHorizontalScrollIndicator = false
            scroll.alwaysBounceHorizontal = true
            scroll.backgroundColor = UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 0.55)
            scroll.layer.cornerRadius = 5
            scroll.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            scroll.widthAnchor.constraint(greaterThanOrEqualToConstant: 60).isActive = true
            let stack = lanes[index]
            stack.axis = .horizontal
            stack.alignment = .fill
            stack.spacing = 2
            stack.translatesAutoresizingMaskIntoConstraints = false
            scroll.addSubview(stack)
            NSLayoutConstraint.activate([
                stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
                stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
                stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
                stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
            ])
            horizontal.addArrangedSubview(scroll)
            horizontal.heightAnchor.constraint(equalToConstant: 28).isActive = true
            column.addArrangedSubview(horizontal)
        }

        expandedStack.axis = .vertical
        expandedStack.spacing = 3
        expandedStack.translatesAutoresizingMaskIntoConstraints = false
        expandedScroll.showsVerticalScrollIndicator = true
        expandedScroll.addSubview(expandedStack)
        NSLayoutConstraint.activate([
            expandedStack.leadingAnchor.constraint(equalTo: expandedScroll.contentLayoutGuide.leadingAnchor),
            expandedStack.trailingAnchor.constraint(equalTo: expandedScroll.contentLayoutGuide.trailingAnchor),
            expandedStack.topAnchor.constraint(equalTo: expandedScroll.contentLayoutGuide.topAnchor),
            expandedStack.bottomAnchor.constraint(equalTo: expandedScroll.contentLayoutGuide.bottomAnchor),
            expandedStack.widthAnchor.constraint(equalTo: expandedScroll.frameLayoutGuide.widthAnchor)
        ])
        column.addArrangedSubview(expandedScroll)
        expandedScroll.isHidden = true

        reopenButton.setTitle("⌨  キーボードを開く", for: .normal)
        reopenButton.tintColor = .white
        reopenButton.backgroundColor = compactColor
        reopenButton.layer.cornerRadius = 8
        reopenButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        reopenButton.heightAnchor.constraint(equalToConstant: 31).isActive = true
        reopenButton.addTarget(self, action: #selector(toggle), for: .touchUpInside)
        column.addArrangedSubview(reopenButton)
        reopenButton.isHidden = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }

    @objc private func toggle() {
        setCollapsed(!isCollapsed)
    }

    func setCollapsed(_ collapsed: Bool) {
        guard isCollapsed != collapsed else { return }
        isCollapsed = collapsed
        toggleButton.isHidden = collapsed
        expandedScroll.isHidden = !collapsed
        reopenButton.isHidden = !collapsed
        renderExpanded()
        onCollapseChange?(collapsed)
    }

    func update(normal: [String], synonyms: [String], selected: String?) {
        fullNormal = Array(normal.prefix(100))
        fullSynonyms = Array(synonyms.prefix(100))
        self.selected = selected
        // Distribute distinct synonym choices across two rows.
        let half = (fullSynonyms.count + 1) / 2
        let upper = Array(fullSynonyms.prefix(half))
        let lower = Array(fullSynonyms.dropFirst(half))
        for (index, values) in [upper, lower, fullNormal].enumerated() {
            let stack = lanes[index]
            stack.arrangedSubviews.forEach {
                stack.removeArrangedSubview($0)
                $0.removeFromSuperview()
            }
            if values.isEmpty {
                let hint = UILabel()
                hint.text = index == 2 ? "かなを入力すると変換候補を表示" : "候補なし"
                hint.textColor = UIColor(white: 0.60, alpha: 1)
                hint.font = .systemFont(ofSize: 11)
                stack.addArrangedSubview(hint)
            } else {
                for value in values {
                    stack.addArrangedSubview(makeChip(value))
                }
            }
        }
        if isCollapsed { renderExpanded() }
    }

    private func makeChip(_ value: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(value, for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 12)
        button.titleLabel?.lineBreakMode = .byTruncatingTail
        button.backgroundColor = value == selected ? .systemBlue : compactColor
        button.layer.cornerRadius = 6
        button.contentEdgeInsets = UIEdgeInsets(top: 3, left: 6, bottom: 3, right: 6)
        button.heightAnchor.constraint(equalToConstant: 27).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.onSelect?(value) }, for: .touchUpInside)
        button.accessibilityLabel = value
        return button
    }

    private func renderExpanded() {
        expandedStack.arrangedSubviews.forEach {
            expandedStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        let normalSet = Set(fullNormal)
        let values = fullNormal + fullSynonyms.filter { !normalSet.contains($0) }
        // Short-word readings can show three columns; longer phrases keep two
        // wide columns so users can still recognize what they are selecting.
        let shortCount = values.filter { $0.count <= 6 }.count
        let columns = bounds.width >= 340 && shortCount * 5 >= values.count * 4 ? 3 : 2
        for offset in stride(from: 0, to: values.count, by: columns) {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 3
            for index in offset..<min(offset + columns, values.count) {
                row.addArrangedSubview(makeChip(values[index]))
            }
            let filled = min(columns, values.count - offset)
            if filled < columns {
                for _ in filled..<columns { row.addArrangedSubview(UIView()) }
            }
            expandedStack.addArrangedSubview(row)
        }
    }
}
