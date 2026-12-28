//
//  PGTabBar.swift
//  MobileManager
//
//  底部 Tab：健康 · 电池 · 清理 · 监控 · 我的。未选中项为灰度 emoji + 次级文字色。
//

import UIKit
import SnapKit
import CoreImage

final class PGTabBar: UIView {

    var onSelect: ((AppTab) -> Void)?
    private(set) var selectedTab: AppTab = .home
    private var items: [TabItem] = []
    private let stack = UIStackView(axis: .horizontal, distribution: .fillEqually)
    private var stackLeading: Constraint?
    private var stackTrailing: Constraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
        addSubview(blur)
        blur.snp.makeConstraints { $0.edges.equalToSuperview() }
        let tint = UIView()
        tint.backgroundColor = PG.Color.screen.withAlphaComponent(0.92)
        addSubview(tint)
        tint.snp.makeConstraints { $0.edges.equalToSuperview() }
        let line = HairlineView()
        addSubview(line)
        line.snp.makeConstraints { $0.top.leading.trailing.equalToSuperview() }

        addSubview(stack)
        stack.snp.makeConstraints {
            $0.top.equalToSuperview().inset(8)
            $0.height.equalTo(48)
            stackLeading = $0.leading.equalTo(safeAreaLayoutGuide).inset(8).constraint
            stackTrailing = $0.trailing.equalTo(safeAreaLayoutGuide).inset(8).constraint
        }

        items = AppTab.allCases.map { tab in
            let item = TabItem(tab: tab)
            item.addAction(UIAction { [weak self] _ in self?.onSelect?(tab) }, for: .touchUpInside)
            stack.addArrangedSubview(item)
            return item
        }
        accessibilityTraits = .tabBar
        setSelected(.home)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSelected(_ tab: AppTab) {
        selectedTab = tab
        items.forEach { $0.isSelected = $0.tab == tab }
    }

    /// 书本半折时标签栏只占右半屏，左侧额外留白以避开折痕带
    func setHorizontalPadding(leading: CGFloat, trailing: CGFloat) {
        stackLeading?.update(inset: leading)
        stackTrailing?.update(inset: trailing)
    }
}

private final class TabItem: UIControl {

    let tab: AppTab
    private let iconView = UIImageView()
    private let titleLabel = UILabel(font: PG.Font.medium(10), alignment: .center)
    private let activeIcon: UIImage
    private let inactiveIcon: UIImage

    init(tab: AppTab) {
        self.tab = tab
        activeIcon = EmojiImage.make(tab.icon, size: 20)
        inactiveIcon = EmojiImage.grayscale(activeIcon, alpha: 0.6)
        super.init(frame: .zero)
        titleLabel.text = tab.title
        iconView.contentMode = .center
        let stack = UIStackView(axis: .vertical, spacing: 4, alignment: .center, views: [iconView, titleLabel])
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.snp.makeConstraints { $0.center.equalToSuperview() }
        isAccessibilityElement = true
        accessibilityLabel = tab.title
        updateAppearance()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    private func updateAppearance() {
        iconView.image = isSelected ? activeIcon : inactiveIcon
        titleLabel.textColor = isSelected ? PG.Color.mint : PG.Color.t2
        accessibilityTraits = isSelected ? [.button, .selected] : .button
    }
}

enum EmojiImage {

    private static let context = CIContext()

    static func make(_ emoji: String, size: CGFloat) -> UIImage {
        let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size)]
        let textSize = (emoji as NSString).size(withAttributes: attributes)
        return UIGraphicsImageRenderer(size: textSize).image { _ in
            (emoji as NSString).draw(at: .zero, withAttributes: attributes)
        }
    }

    static func grayscale(_ image: UIImage, alpha: CGFloat) -> UIImage {
        guard let input = CIImage(image: image),
              let filter = CIFilter(name: "CIColorControls") else { return image }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(0, forKey: kCIInputSaturationKey)
        guard let output = filter.outputImage,
              let cgImage = context.createCGImage(output, from: output.extent) else { return image }
        let gray = UIImage(cgImage: cgImage, scale: image.scale, orientation: .up)
        return UIGraphicsImageRenderer(size: image.size).image { _ in
            gray.draw(at: .zero, blendMode: .normal, alpha: alpha)
        }
    }
}
