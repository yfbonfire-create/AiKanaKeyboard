import UIKit

/// Conversion candidates with optional related-word rows and a compact reopen bar.
final class AiKanaCandidateShelf: UIView {
    var onSelect: ((String) -> Void)?
    var onRequestNetwork: (() -> Void)?
    var onCloseExpanded: (() -> Void)?
    var isExpanded: Bool { display == .expanded }
    private var networkWords: [String] = []
    private var networkMessage = ""
    private var networkEnabled = true
    private var networkTitle = "候補追加"
    var onHeightChange: (() -> Void)?
    var hidesKeys: Bool { display != .compact }
    var preferredHeight: CGFloat {
        switch display {
        case .compact: return activeGroup == nil ? 30 : 61
        case .collapsed: return 36
        case .expanded, .utility: return 365
        }
    }

    private enum Display { case compact, collapsed, expanded, utility }
    private enum Group: Equatable { case synonyms, paraphrases, corrections }

    private var display: Display = .compact
    private var showsGrid: Bool { display == .expanded || display == .utility }
    private let relatedRow = UIStackView()
    private let conversionRow = UIStackView()
    private let relatedLane = UIStackView()
    private let conversionLane = UIStackView()
    private let relatedScroll = UIScrollView()
    private let conversionScroll = UIScrollView()
    private let synonymsButton = UIButton(type: .system)
    private let paraphrasesButton = UIButton(type: .system)
    private let correctionsButton = UIButton(type: .system)
    private var activeGroup: Group?
    private var reading = ""
    private var relatedContextChanged = false
    private let expandedScroll = UIScrollView()
    private let expandedStack = UIStackView()
    private let closeButton = UIButton(type: .system)
    private let expandButton = UIButton(type: .system)
    private let reopenButton = UIButton(type: .system)
    private var fullNormal: [String] = []
    private var fullSynonyms: [String] = []
    private var fullParaphrases: [String] = []
    private var fullCorrections: [String] = []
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

        configureRow(relatedRow, scroll: relatedScroll, lane: relatedLane)
        configureRow(conversionRow, scroll: conversionScroll, lane: conversionLane)
        configureGroupButton(synonymsButton, title: "類語", color: .systemTeal, group: .synonyms)
        configureGroupButton(paraphrasesButton, title: "言換", color: .systemOrange, group: .paraphrases)
        conversionRow.insertArrangedSubview(synonymsButton, at: 0)
        conversionRow.insertArrangedSubview(paraphrasesButton, at: 1)
        configureGroupButton(correctionsButton, title: "訂正", color: .systemPurple, group: .corrections)
        conversionRow.insertArrangedSubview(correctionsButton, at: 2)
        styleBadge(closeButton, title: "⌄", color: .systemBlue)
        closeButton.accessibilityLabel = "キーボードを閉じる"
        closeButton.accessibilityIdentifier = "keyboardCollapse"
        closeButton.addAction(UIAction { [weak self] _ in self?.setCollapsed(true) }, for: .touchUpInside)
        conversionRow.addArrangedSubview(closeButton)
        styleBadge(expandButton, title: "□", color: .systemPink)
        expandButton.accessibilityLabel = "変換候補を拡大"
        expandButton.accessibilityIdentifier = "candidateExpand"
        expandButton.addAction(UIAction { [weak self] _ in self?.setDisplay(.expanded) }, for: .touchUpInside)
        conversionRow.addArrangedSubview(expandButton)
        for button in [closeButton, expandButton] {
            button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
            button.widthAnchor.constraint(equalToConstant: 30).isActive = true
        }
        expandedScroll.accessibilityIdentifier = "expandedCandidates"
        column.addArrangedSubview(relatedRow)
        column.addArrangedSubview(conversionRow)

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
        let reopenHeight = reopenButton.heightAnchor.constraint(equalToConstant: 31)
        reopenHeight.priority = .defaultHigh
        reopenHeight.isActive = true
        reopenButton.addAction(UIAction { [weak self] _ in self?.setCollapsed(false) }, for: .touchUpInside)
        column.addArrangedSubview(reopenButton)
        reopenButton.accessibilityIdentifier = "keyboardReopen"
        relatedRow.accessibilityIdentifier = "relatedCandidateRow"
        updateVisibility()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }

    private func configureRow(_ row: UIStackView, scroll: UIScrollView, lane: UIStackView) {
        row.axis = .horizontal
        row.spacing = 3
        scroll.showsHorizontalScrollIndicator = false
        scroll.backgroundColor = compactColor
        scroll.layer.cornerRadius = 5
        lane.axis = .horizontal
        lane.alignment = .center
        lane.spacing = 2
        lane.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(lane)
        NSLayoutConstraint.activate([
            lane.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            lane.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            lane.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            lane.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            lane.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        row.addArrangedSubview(scroll)
        let height = row.heightAnchor.constraint(equalToConstant: 28)
        height.priority = .defaultHigh
        height.isActive = true
    }

    private func styleBadge(_ button: UIButton, title: String, color: UIColor) {
        button.setTitle(title, for: .normal)
        button.setTitleColor(color, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        button.backgroundColor = color.withAlphaComponent(0.20)
        button.layer.cornerRadius = 6
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 5, bottom: 0, right: 5)
    }

    private func configureGroupButton(_ button: UIButton, title: String, color: UIColor, group: Group) {
        styleBadge(button, title: title, color: color)
        button.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.activeGroup = self.activeGroup == group ? nil : group
            self.relatedScroll.setContentOffset(.zero, animated: false)
            self.renderRelated()
            self.updateVisibility()
            self.onHeightChange?()
        }, for: .touchUpInside)
    }

    func setCollapsed(_ collapsed: Bool) {
        setDisplay(collapsed ? .collapsed : .compact)
    }

    func setUtilityGrid(_ visible: Bool) {
        if visible { setDisplay(.utility) }
        else if display == .utility { setDisplay(.compact) }
    }

    private func setDisplay(_ next: Display) {
        guard display != next else { return }
        let leavingExpanded = isExpanded
        display = next
        if leavingExpanded {
            expandedStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
            onCloseExpanded?()
        }
        activeGroup = nil
        if showsGrid {
            renderExpanded()
            expandedScroll.setContentOffset(.zero, animated: false)
        }
        updateVisibility()
        onHeightChange?()
    }

    private func updateVisibility() {
        relatedRow.isHidden = hidesKeys || activeGroup == nil
        conversionRow.isHidden = hidesKeys
        expandedScroll.isHidden = !showsGrid
        reopenButton.isHidden = !hidesKeys
        expandButton.isEnabled = !fullNormal.isEmpty
        expandButton.alpha = expandButton.isEnabled ? 1 : 0.55
        synonymsButton.isHidden = fullSynonyms.isEmpty
        paraphrasesButton.isHidden = fullParaphrases.isEmpty
        correctionsButton.isHidden = fullCorrections.isEmpty
        synonymsButton.isSelected = activeGroup == .synonyms
        paraphrasesButton.isSelected = activeGroup == .paraphrases
        correctionsButton.isSelected = activeGroup == .corrections
    }

    func setRelatedContext(reading: String, paraphrases: [String], corrections: [String] = []) {
        if self.reading != reading {
            relatedContextChanged = activeGroup != nil
            activeGroup = nil
            conversionScroll.setContentOffset(.zero, animated: false)
            relatedScroll.setContentOffset(.zero, animated: false)
        }
        self.reading = reading
        fullParaphrases = paraphrases
        fullCorrections = corrections
    }

    func update(normal: [String], synonyms: [String], selected: String?) {
        let previousHeight = preferredHeight
        fullNormal = Array(normal.prefix(400))
        let conversions = Set(fullNormal)
        fullSynonyms = Array(synonyms.prefix(100)).filter { !conversions.contains($0) }
        fullParaphrases.removeAll { conversions.contains($0) }
        self.selected = selected
        if (activeGroup == .synonyms && fullSynonyms.isEmpty) ||
            (activeGroup == .paraphrases && fullParaphrases.isEmpty) ||
            (activeGroup == .corrections && fullCorrections.isEmpty) {
            activeGroup = nil
        }
        render(fullNormal, in: conversionLane)
        if fullNormal.isEmpty {
            let hint = UILabel()
            hint.text = "入力すると変換候補を表示"
            hint.textColor = UIColor(white: 0.60, alpha: 1)
            hint.font = .systemFont(ofSize: 11)
            conversionLane.addArrangedSubview(hint)
        }
        renderRelated()
        if showsGrid { renderExpanded() }
        updateVisibility()
        if preferredHeight != previousHeight || relatedContextChanged { onHeightChange?() }
        relatedContextChanged = false
    }

    private func renderRelated() {
        let values: [String]
        switch activeGroup {
        case .synonyms: values = fullSynonyms
        case .paraphrases: values = fullParaphrases
        case .corrections: values = fullCorrections
        case nil: values = []
        }
        render(values, in: relatedLane)
    }

    private func render(_ values: [String], in lane: UIStackView) {
        lane.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for value in values { lane.addArrangedSubview(makeChip(value)) }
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
        button.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let reopenAfterSelection = self.display == .expanded
            self.onSelect?(value)
            if reopenAfterSelection { self.setCollapsed(false) }
        }, for: .touchUpInside)
        button.accessibilityLabel = value
        return button
    }

    func updateNetwork(words: [String], title: String, message: String, enabled: Bool, reveal: Bool = false) {
        networkWords = words
        networkTitle = title
        networkMessage = message
        networkEnabled = enabled
        guard isExpanded else { return }
        renderExpanded()
        if reveal {
            layoutIfNeeded()
            let bottom = max(0, expandedScroll.contentSize.height - expandedScroll.bounds.height)
            expandedScroll.setContentOffset(CGPoint(x: 0, y: bottom), animated: false)
        }
    }

    private func renderExpanded() {
        expandedStack.arrangedSubviews.forEach {
            expandedStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        let extra = isExpanded ? AiKanaGoogleCandidates.additions(networkWords, excluding: fullNormal) : []
        let extraSet = Set(extra)
        let values = fullNormal + extra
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
                let chip = makeChip(values[index])
                if extraSet.contains(values[index]) { chip.setTitleColor(.systemTeal, for: .normal) }
                row.addArrangedSubview(chip)
            }
            let filled = min(columns, values.count - offset)
            if filled < columns {
                for _ in filled..<columns { row.addArrangedSubview(UIView()) }
            }
            expandedStack.addArrangedSubview(row)
        }
        if isExpanded, onRequestNetwork != nil {
            if !networkMessage.isEmpty {
                let message = UILabel()
                message.numberOfLines = 0
                message.textColor = .white
                message.font = .systemFont(ofSize: 12)
                message.text = networkMessage
                expandedStack.addArrangedSubview(message)
            }
            let button = UIButton(type: .system)
            styleBadge(button, title: networkTitle, color: .systemTeal)
            button.accessibilityIdentifier = "networkCandidateAdd"
            button.heightAnchor.constraint(equalToConstant: 42).isActive = true
            button.isEnabled = networkEnabled
            button.addAction(UIAction { [weak self] _ in self?.onRequestNetwork?() }, for: .touchUpInside)
            expandedStack.addArrangedSubview(button)
        }
    }
}
