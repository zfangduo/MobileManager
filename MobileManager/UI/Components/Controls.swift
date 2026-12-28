//
//  Controls.swift
//  MobileManager
//
//  按钮、Chip、开关。所有可点控件的点击区域不小于 44pt。
//

import UIKit
import SnapKit

/// 视觉尺寸小于 44pt 时，向外扩展点击区域
class ExpandedHitButton: UIButton {
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let dx = max(0, PG.Metric.tap - bounds.width) / 2
        let dy = max(0, PG.Metric.tap - bounds.height) / 2
        return bounds.insetBy(dx: -dx, dy: -dy).contains(point)
    }
}

/// 主操作：薄荷→青蓝渐变 + mint 28% 发光投影
final class PrimaryButton: UIControl {

    private let gradient = GradientView(colors: PG.Gradient.mint)
    private let titleLabel = UILabel(font: PG.Font.bold(16), color: PG.Color.onMint, alignment: .center)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let height: CGFloat

    var title: String? {
        get { titleLabel.text }
        set {
            titleLabel.text = newValue
            accessibilityLabel = newValue
        }
    }

    var isLoading = false {
        didSet {
            spinner.color = PG.Color.onMint
            isLoading ? spinner.startAnimating() : spinner.stopAnimating()
            titleLabel.alpha = isLoading ? 0 : 1
            isUserInteractionEnabled = !isLoading
        }
    }

    override var isEnabled: Bool {
        didSet { updateAppearance() }
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.12) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
            }
        }
    }

    init(title: String, fontSize: CGFloat = 16, height: CGFloat = 52, radius: CGFloat = 16) {
        self.height = height
        super.init(frame: .zero)
        titleLabel.font = PG.Font.bold(fontSize)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        self.title = title
        isAccessibilityElement = true
        accessibilityTraits = .button

        gradient.layer.cornerRadius = radius
        gradient.layer.cornerCurve = .continuous
        gradient.clipsToBounds = true
        addSubview(gradient)
        gradient.snp.makeConstraints { $0.edges.equalToSuperview() }
        addSubview(titleLabel)
        titleLabel.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.leading.greaterThanOrEqualToSuperview().inset(12)
            $0.trailing.lessThanOrEqualToSuperview().inset(12)
        }
        addSubview(spinner)
        spinner.snp.makeConstraints { $0.center.equalToSuperview() }
        snp.makeConstraints { $0.height.equalTo(height) }

        layer.shadowColor = PG.Color.mint.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 12)
        layer.shadowRadius = 17
        updateAppearance()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func updateAppearance() {
        alpha = isEnabled ? 1 : 0.35
        layer.shadowOpacity = isEnabled ? 0.28 : 0
        accessibilityTraits = isEnabled ? .button : [.button, .notEnabled]
    }
}

/// 次操作：深色底 + 1px 亮边
final class GhostButton: UIButton {

    init(title: String, fontSize: CGFloat = 14, height: CGFloat = 48, radius: CGFloat = 14) {
        super.init(frame: .zero)
        var config = UIButton.Configuration.plain()
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18)
        configuration = config
        backgroundColor = PG.Color.card2
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.line.cgColor
        setTitle(title, fontSize: fontSize)
        snp.makeConstraints { $0.height.equalTo(max(height, PG.Metric.tap)) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private var fontSize: CGFloat = 14

    func setTitle(_ title: String, fontSize: CGFloat? = nil) {
        if let fontSize { self.fontSize = fontSize }
        let size = self.fontSize
        configuration?.attributedTitle = AttributedString(title, attributes: AttributeContainer([
            .font: PG.Font.semibold(size),
            .foregroundColor: PG.Color.t1,
        ]))
        accessibilityLabel = title
    }
}

/// 建议行右侧的「立即清理 / 查看」胶囊按钮
final class PillButton: ExpandedHitButton {

    init(title: String, tint: UIColor = PG.Color.mint) {
        super.init(frame: .zero)
        var config = UIButton.Configuration.plain()
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 13, bottom: 8, trailing: 13)
        config.attributedTitle = AttributedString(title, attributes: AttributeContainer([
            .font: PG.Font.semibold(11.5),
            .foregroundColor: tint,
        ]))
        configuration = config
        backgroundColor = tint.withAlphaComponent(0.1)
        layer.cornerRadius = 16
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        snp.makeConstraints { $0.height.greaterThanOrEqualTo(32) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }
}

/// 44×44 的页头图标按钮（🔔 🔋 🧹 ⚡ ⚙️）
final class SideIconButton: UIButton {

    init(emoji: String, accessibilityLabel: String) {
        super.init(frame: .zero)
        backgroundColor = PG.Color.card
        layer.cornerRadius = 13
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.line.cgColor
        setTitle(emoji, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 16)
        self.accessibilityLabel = accessibilityLabel
        snp.makeConstraints { $0.size.equalTo(PG.Metric.tap) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

final class ChipView: UIView {

    enum Style {
        case mint, warn, danger, gold

        var foreground: UIColor {
            switch self {
            case .mint: return PG.Color.mint
            case .warn: return PG.Color.amber
            case .danger: return PG.Color.red
            case .gold: return PG.Color.gold
            }
        }

        var background: UIColor {
            switch self {
            case .mint: return PG.Color.mint.withAlphaComponent(0.1)
            case .warn: return PG.Color.amber.withAlphaComponent(0.12)
            case .danger: return PG.Color.red.withAlphaComponent(0.12)
            case .gold: return PG.Color.gold.withAlphaComponent(0.12)
            }
        }
    }

    private let label = UILabel(font: PG.Font.medium(11))

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    var style: Style {
        didSet { applyStyle() }
    }

    init(_ text: String, style: Style = .mint, fontSize: CGFloat = 11, insets: UIEdgeInsets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)) {
        self.style = style
        super.init(frame: .zero)
        label.text = text
        label.font = PG.Font.medium(fontSize)
        addSubview(label)
        label.snp.makeConstraints { $0.edges.equalToSuperview().inset(insets) }
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        isAccessibilityElement = true
        applyStyle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var accessibilityLabel: String? {
        get { label.text }
        set {}
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    private func applyStyle() {
        label.textColor = style.foreground
        backgroundColor = style.background
    }
}

/// 设计稿开关：52×31 轨道 + 25pt 白色圆钮，点击区域 52×44
final class PGToggle: UIControl {

    private let track = UIView()
    private let knob = UIView()

    var isOn: Bool {
        didSet { updateAppearance(animated: true) }
    }

    init(isOn: Bool) {
        self.isOn = isOn
        super.init(frame: .zero)
        isAccessibilityElement = true
        accessibilityTraits = .button

        track.isUserInteractionEnabled = false
        track.layer.cornerRadius = 15.5
        addSubview(track)
        track.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.width.equalTo(52)
            $0.height.equalTo(31)
        }

        knob.isUserInteractionEnabled = false
        knob.backgroundColor = .white
        knob.layer.cornerRadius = 12.5
        knob.layer.shadowColor = UIColor.black.cgColor
        knob.layer.shadowOpacity = 0.2
        knob.layer.shadowRadius = 2
        knob.layer.shadowOffset = CGSize(width: 0, height: 1)
        track.addSubview(knob)
        knob.frame = CGRect(x: 3, y: 3, width: 25, height: 25)

        snp.makeConstraints {
            $0.width.equalTo(52)
            $0.height.equalTo(PG.Metric.tap)
        }
        addTarget(self, action: #selector(toggle), for: .touchUpInside)
        updateAppearance(animated: false)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func toggle() {
        isOn.toggle()
        Haptics.selection()
        sendActions(for: .valueChanged)
    }

    private func updateAppearance(animated: Bool) {
        let changes = {
            self.track.backgroundColor = self.isOn ? PG.Color.mint : PG.Color.card2
            self.track.layer.borderWidth = self.isOn ? 0 : 1
            self.track.layer.borderColor = PG.Color.line.cgColor
            self.knob.frame.origin.x = self.isOn ? 24 : 3
        }
        animated ? UIView.animate(withDuration: 0.2, animations: changes) : changes()
        accessibilityValue = isOn ? "已开启" : "已关闭"
    }
}
