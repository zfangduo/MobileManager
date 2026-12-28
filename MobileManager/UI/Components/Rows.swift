//
//  Rows.swift
//  MobileManager
//
//  页头、指标卡、建议行、分类行、菜单行、数据格、Premium 锁定卡。
//

import UIKit
import SnapKit

/// 页头：Large Title 28/700 + 日期/说明 + 右侧图标按钮或 Chip
final class PageHeaderView: UIView {

    let titleLabel = UILabel(font: PG.Font.largeTitle)
    let subtitleLabel = UILabel(font: PG.Font.regular(12), color: PG.Color.t2, lines: 2)

    init(title: String, subtitle: String?, accessory: UIView? = nil) {
        super.init(frame: .zero)
        titleLabel.text = title
        titleLabel.accessibilityTraits = .header
        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = subtitle == nil

        let texts = UIStackView(axis: .vertical, spacing: 3, views: [titleLabel, subtitleLabel])
        addSubview(texts)
        texts.snp.makeConstraints { $0.top.leading.bottom.equalToSuperview() }

        if let accessory {
            addSubview(accessory)
            accessory.snp.makeConstraints {
                $0.trailing.equalToSuperview()
                $0.centerY.equalTo(texts)
                $0.leading.greaterThanOrEqualTo(texts.snp.trailing).offset(12)
            }
        } else {
            texts.snp.makeConstraints { $0.trailing.lessThanOrEqualToSuperview() }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 首页三张指标卡
final class QuickStatCard: UIControl {

    private let valueLabel = UILabel(font: PG.Font.heavy(17), alignment: .center)
    private let caption: String

    init(icon: String, caption: String, color: UIColor) {
        self.caption = caption
        super.init(frame: .zero)
        backgroundColor = PG.Color.card
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.line.cgColor
        valueLabel.textColor = color
        isAccessibilityElement = true
        accessibilityTraits = .button

        let iconLabel = UILabel(icon, font: .systemFont(ofSize: 20), alignment: .center)
        let captionLabel = UILabel(caption, font: PG.Font.regular(10.5), color: PG.Color.t2, alignment: .center)
        let stack = UIStackView(axis: .vertical, spacing: 3, alignment: .center, views: [iconLabel, valueLabel, captionLabel])
        stack.setCustomSpacing(4, after: iconLabel)
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setValue(_ value: String, unit: String? = nil) {
        let text = NSMutableAttributedString(string: value, attributes: [.font: PG.Font.heavy(17)])
        if let unit {
            text.append(NSAttributedString(string: unit, attributes: [.font: PG.Font.heavy(11)]))
        }
        valueLabel.attributedText = text
        accessibilityLabel = "\(caption) \(value)\(unit ?? "")"
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.75 : 1 }
    }
}

/// 健康建议行
final class SuggestionRow: UIView {

    let titleLabel = UILabel(font: PG.Font.semibold(12.5), lines: 2)
    let subtitleLabel = UILabel(font: PG.Font.regular(10.5), color: PG.Color.t2, lines: 2)
    let actionButton: PillButton

    init(icon: String, tint: UIColor, title: String, subtitle: String, action: String) {
        actionButton = PillButton(title: action)
        super.init(frame: .zero)
        titleLabel.text = title
        subtitleLabel.text = subtitle

        let tile = IconTile(emoji: icon, size: 36, radius: 12, background: tint.withAlphaComponent(0.12), fontSize: 16)
        let texts = UIStackView(axis: .vertical, spacing: 2, views: [titleLabel, subtitleLabel])
        let row = UIStackView(axis: .horizontal, spacing: 11, alignment: .center, views: [tile, texts, actionButton])
        addSubview(row)
        row.snp.makeConstraints {
            $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 11, left: 0, bottom: 11, right: 0))
            $0.height.greaterThanOrEqualTo(42)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 清理分类行，支持「可清理 / 扫描状态 / 已清理」三种外观
final class CategoryRow: UIControl {

    enum Status {
        case reclaimable
        case scanDone
        case scanning
        case waiting
        case cleared
    }

    let category: CleanCategory
    private let subtitleLabel = UILabel(font: PG.Font.regular(10.5), color: PG.Color.t2, lines: 2)
    private let trailing = UIStackView(axis: .horizontal, spacing: 6, alignment: .center)
    private let titleLabel: UILabel

    init(category: CleanCategory) {
        self.category = category
        titleLabel = UILabel(category.name, font: PG.Font.semibold(13))
        super.init(frame: .zero)
        isAccessibilityElement = true

        let tile = IconTile(emoji: category.icon, size: 40, radius: 13, background: category.tint.withAlphaComponent(0.12), fontSize: 18)
        let texts = UIStackView(axis: .vertical, spacing: 2, views: [titleLabel, subtitleLabel])
        let row = UIStackView(axis: .horizontal, spacing: 11, alignment: .center, views: [tile, texts, trailing])
        row.isUserInteractionEnabled = false
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        subtitleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        trailing.setContentHuggingPriority(.required, for: .horizontal)
        trailing.setContentCompressionResistancePriority(.required, for: .horizontal)
        addSubview(row)
        row.snp.makeConstraints {
            $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0))
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ status: Status) {
        trailing.removeAllArranged()
        alpha = 1
        isEnabled = true
        switch status {
        case .reclaimable:
            subtitleLabel.text = category.summary
            let size = UILabel(Format.size(mb: category.totalMB), font: PG.Font.heavy(13))
            let chevron = UILabel("›", font: PG.Font.regular(18), color: PG.Color.t3)
            trailing.addArrangedSubview(size)
            trailing.addArrangedSubview(chevron)
            accessibilityTraits = .button
            accessibilityHint = "打开选择页"
        case .scanDone:
            subtitleLabel.text = category.scanDescription
            trailing.addArrangedSubview(ChipView("✓"))
            isEnabled = false
        case .scanning:
            subtitleLabel.text = category.scanDescription
            trailing.addArrangedSubview(UILabel("进行中", font: PG.Font.regular(11), color: PG.Color.mint))
            isEnabled = false
        case .waiting:
            subtitleLabel.text = category.scanDescription
            trailing.addArrangedSubview(UILabel("等待", font: PG.Font.regular(11), color: PG.Color.t3))
            isEnabled = false
        case .cleared:
            subtitleLabel.text = "已清理 · 可在「最近删除」恢复"
            trailing.addArrangedSubview(ChipView("✓ 完成"))
            alpha = 0.55
            isEnabled = false
        }
        for view in trailing.arrangedSubviews {
            view.setContentHuggingPriority(.required, for: .horizontal)
            view.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        if status != .reclaimable {
            accessibilityTraits = .staticText
            accessibilityHint = nil
        }
        let trailingText = trailing.arrangedSubviews.compactMap { ($0 as? UILabel)?.text ?? $0.accessibilityLabel }.joined(separator: " ")
        accessibilityLabel = "\(category.name)，\(subtitleLabel.text ?? "")，\(trailingText)"
    }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? UIColor(white: 1, alpha: 0.03) : .clear }
    }
}

/// 「我的」页设置行
final class MenuRow: UIControl {

    let detailLabel = UILabel(font: PG.Font.regular(11), color: PG.Color.t3)
    private let title: String

    init(icon: String, title: String, detail: String) {
        self.title = title
        super.init(frame: .zero)
        detailLabel.text = detail
        isAccessibilityElement = true
        accessibilityTraits = .button

        let tile = IconTile(emoji: icon, size: 31, radius: 10, background: PG.Color.card2, fontSize: 14)
        let titleLabel = UILabel(title, font: PG.Font.regular(13.5))
        let row = UIStackView(axis: .horizontal, spacing: 11, alignment: .center, views: [tile, titleLabel, UIView(), detailLabel])
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.snp.makeConstraints {
            $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0))
            $0.height.greaterThanOrEqualTo(31)
        }
        updateAccessibility()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setDetail(_ detail: String) {
        detailLabel.text = detail
        updateAccessibility()
    }

    private func updateAccessibility() {
        let detail = (detailLabel.text ?? "").replacingOccurrences(of: "›", with: "").trimmingCharacters(in: .whitespaces)
        accessibilityLabel = detail.isEmpty ? title : "\(title)，\(detail)"
    }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? UIColor(white: 1, alpha: 0.03) : .clear }
    }
}

/// 电池页 2×2 数据格
final class StatTile: UIView {

    let valueLabel = UILabel(font: PG.Font.heavy(17))

    init(label: String) {
        super.init(frame: .zero)
        backgroundColor = PG.Color.card
        layer.cornerRadius = 14
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.line.cgColor
        let caption = UILabel(label, font: PG.Font.regular(10.5), color: PG.Color.t2)
        let stack = UIStackView(axis: .vertical, spacing: 4, views: [caption, valueLabel])
        addSubview(stack)
        stack.snp.makeConstraints { $0.edges.equalToSuperview().inset(11) }
        isAccessibilityElement = true
        accessibilityLabel = label
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setValue(_ value: String, unit: String? = nil, color: UIColor = PG.Color.t1) {
        let text = NSMutableAttributedString(string: value, attributes: [.font: PG.Font.heavy(17), .foregroundColor: color])
        if let unit {
            text.append(NSAttributedString(string: unit, attributes: [.font: PG.Font.semibold(11), .foregroundColor: color == PG.Color.t1 ? PG.Color.t3 : color]))
        }
        valueLabel.attributedText = text
        accessibilityValue = text.string
    }
}

/// 金色 Premium 锁定卡（完整充电历史、性能压力测试）
final class PremiumLockCard: UIControl {

    private let chip = ChipView("🔒 Premium", style: .gold)
    private let title: String

    init(icon: String, title: String, subtitle: String) {
        self.title = title
        super.init(frame: .zero)
        layer.cornerRadius = 17
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.gold.withAlphaComponent(0.28).cgColor
        clipsToBounds = true
        isAccessibilityElement = true
        accessibilityTraits = .button

        let gradient = GradientView(colors: [PG.Color.gold.withAlphaComponent(0.13), PG.Color.gold.withAlphaComponent(0.03)])
        addSubview(gradient)
        gradient.snp.makeConstraints { $0.edges.equalToSuperview() }

        let iconLabel = UILabel(icon, font: .systemFont(ofSize: 19))
        let titleLabel = UILabel(title, font: PG.Font.bold(13), color: PG.Color.gold)
        let subtitleLabel = UILabel(subtitle, font: PG.Font.regular(10.5), color: PG.Color.t2, lines: 2)
        let texts = UIStackView(axis: .vertical, spacing: 3, views: [titleLabel, subtitleLabel])
        let row = UIStackView(axis: .horizontal, spacing: 11, alignment: .center, views: [iconLabel, texts, chip])
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.snp.makeConstraints { $0.edges.equalToSuperview().inset(14) }
        setUnlocked(false)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setUnlocked(_ unlocked: Bool) {
        chip.text = unlocked ? "已解锁" : "🔒 Premium"
        chip.style = unlocked ? .mint : .gold
        accessibilityLabel = "\(title)，\(unlocked ? "已解锁" : "Premium 功能")"
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.12) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.985, y: 0.985) : .identity
            }
        }
    }
}
