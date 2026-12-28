//
//  Primitives.swift
//  MobileManager
//
//  基础视图：渐变、卡片、文字、图标底块、分隔列表。
//

import UIKit
import SnapKit

final class GradientView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }
    var gradientLayer: CAGradientLayer { layer as! CAGradientLayer }

    init(colors: [UIColor], start: CGPoint = CGPoint(x: 0, y: 0), end: CGPoint = CGPoint(x: 1, y: 1), locations: [NSNumber]? = nil) {
        super.init(frame: .zero)
        setColors(colors)
        gradientLayer.startPoint = start
        gradientLayer.endPoint = end
        gradientLayer.locations = locations
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setColors(_ colors: [UIColor]) {
        gradientLayer.colors = colors.map(\.cgColor)
    }
}

/// R20 卡片：#161C2A 底 + 1px 亮边，不使用投影
class CardView: UIView {

    let contentStack = UIStackView()
    private var backgroundGradient: GradientView?

    init(padding: UIEdgeInsets = UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18),
         radius: CGFloat = PG.Metric.radiusCard,
         spacing: CGFloat = 0) {
        super.init(frame: .zero)
        backgroundColor = PG.Color.card
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = PG.Color.line.cgColor
        clipsToBounds = true

        contentStack.axis = .vertical
        contentStack.spacing = spacing
        addSubview(contentStack)
        contentStack.snp.makeConstraints { $0.edges.equalToSuperview().inset(padding) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 斜向渐变底，如评分卡 `linear-gradient(160deg, card 55%, tint)`
    func applyTintedBackground(_ tint: UIColor, borderColor: UIColor? = nil) {
        let gradient = GradientView(
            colors: [PG.Color.card, PG.Color.card, tint.composited(over: PG.Color.card)],
            start: CGPoint(x: 0.3, y: 0),
            end: CGPoint(x: 0.7, y: 1),
            locations: [0, 0.55, 1]
        )
        insertSubview(gradient, at: 0)
        gradient.snp.makeConstraints { $0.edges.equalToSuperview() }
        backgroundGradient = gradient
        if let borderColor { layer.borderColor = borderColor.cgColor }
    }

    func add(_ views: UIView...) {
        views.forEach(contentStack.addArrangedSubview)
    }
}

extension UILabel {
    convenience init(_ text: String? = nil, font: UIFont, color: UIColor = PG.Color.t1, lines: Int = 1, alignment: NSTextAlignment = .natural) {
        self.init(frame: .zero)
        self.text = text
        self.font = font
        self.textColor = color
        self.numberOfLines = lines
        self.textAlignment = alignment
        adjustsFontForContentSizeCategory = false
    }
}

extension UIStackView {
    convenience init(axis: NSLayoutConstraint.Axis, spacing: CGFloat = 0, alignment: Alignment = .fill, distribution: Distribution = .fill, views: [UIView] = []) {
        self.init(arrangedSubviews: views)
        self.axis = axis
        self.spacing = spacing
        self.alignment = alignment
        self.distribution = distribution
    }

    func removeAllArranged() {
        arrangedSubviews.forEach {
            removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
    }
}

/// 带淡色底的 emoji 图标块（建议、分类、菜单行左侧）
final class IconTile: UIView {

    init(emoji: String, size: CGFloat, radius: CGFloat, background: UIColor, fontSize: CGFloat) {
        super.init(frame: .zero)
        backgroundColor = background
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        let label = UILabel(emoji, font: .systemFont(ofSize: fontSize), alignment: .center)
        addSubview(label)
        label.snp.makeConstraints { $0.center.equalToSuperview() }
        snp.makeConstraints { $0.size.equalTo(size) }
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 1px 分隔线
final class HairlineView: UIView {
    init() {
        super.init(frame: .zero)
        backgroundColor = PG.Color.line
        snp.makeConstraints { $0.height.equalTo(1) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 行之间带分隔线、最后一行没有分隔线的列表卡片
final class ListCardView: CardView {

    init() {
        super.init(padding: UIEdgeInsets(top: 2, left: 16, bottom: 2, right: 16))
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setRows(_ rows: [UIView]) {
        contentStack.removeAllArranged()
        for (index, row) in rows.enumerated() {
            if index > 0 { contentStack.addArrangedSubview(HairlineView()) }
            contentStack.addArrangedSubview(row)
        }
    }
}

/// 章节标题，如「健康建议」「为什么安全」
final class SectionTitleView: UIView {

    init(_ text: String, topPadding: CGFloat = 8) {
        super.init(frame: .zero)
        let label = UILabel(text, font: PG.Font.bold(15))
        label.accessibilityTraits = .header
        addSubview(label)
        label.snp.makeConstraints {
            $0.top.equalToSuperview().inset(topPadding)
            $0.leading.trailing.bottom.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// 把子视图在水平方向居中包一层，用于居中显示 Chip
final class CenteredContainer: UIView {
    init(_ view: UIView, top: CGFloat = 0, bottom: CGFloat = 0) {
        super.init(frame: .zero)
        addSubview(view)
        view.snp.makeConstraints {
            $0.top.equalToSuperview().inset(top)
            $0.bottom.equalToSuperview().inset(bottom)
            $0.centerX.equalToSuperview()
            $0.leading.greaterThanOrEqualToSuperview()
            $0.trailing.lessThanOrEqualToSuperview()
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
