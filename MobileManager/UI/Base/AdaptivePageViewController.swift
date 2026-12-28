//
//  AdaptivePageViewController.swift
//  MobileManager
//
//  Tab 页基类。页面只声明「页头 + 观看区(primary) + 操作区(secondary)」，
//  布局随 LayoutMode 切换：
//  - compact：单栏纵向滚动
//  - expanded：页头通栏，下方左右两栏
//  - book：同上，两栏以屏幕中线（折痕）为界，中间留出折痕带
//  - tent：上半屏（页头 + 观看区）与下半屏（操作区）各自滚动，不跨折痕
//

import UIKit
import SnapKit

class AdaptivePageViewController: UIViewController {

    /// 底部被标签栏遮挡的高度，由 RootViewController 设置
    var bottomChromeInset: CGFloat = 0 {
        didSet { if oldValue != bottomChromeInset { view.setNeedsLayout() } }
    }

    var mode: LayoutMode { LayoutEnvironment.shared.mode }

    private let mainScroll = UIScrollView()
    private let mainStack = UIStackView(axis: .vertical)
    private let columns = UIView()

    private let topScroll = UIScrollView()
    private let topStack = UIStackView(axis: .vertical)
    private let bottomScroll = UIScrollView()
    private let bottomStack = UIStackView(axis: .vertical)

    private let primaryStack = UIStackView(axis: .vertical, spacing: PG.Metric.stackSpacing)
    private let secondaryStack = UIStackView(axis: .vertical, spacing: PG.Metric.stackSpacing)
    private var header: UIView?
    private var appliedMode: LayoutMode?

    private static let maxContentWidth: CGFloat = 1040

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = PG.Color.screen

        for scroll in [mainScroll, topScroll, bottomScroll] {
            scroll.showsVerticalScrollIndicator = false
            scroll.alwaysBounceVertical = true
            scroll.contentInsetAdjustmentBehavior = .never
            view.addSubview(scroll)
        }
        mainScroll.snp.makeConstraints { $0.edges.equalToSuperview() }
        topScroll.snp.makeConstraints {
            $0.top.leading.trailing.equalToSuperview()
            $0.bottom.equalTo(view.snp.centerY).offset(-PG.Metric.hingeBand / 2)
        }
        bottomScroll.snp.makeConstraints {
            $0.bottom.leading.trailing.equalToSuperview()
            $0.top.equalTo(view.snp.centerY).offset(PG.Metric.hingeBand / 2)
        }

        for (scroll, stack) in [(mainScroll, mainStack), (topScroll, topStack), (bottomScroll, bottomStack)] {
            stack.isLayoutMarginsRelativeArrangement = true
            scroll.addSubview(stack)
            stack.snp.makeConstraints {
                $0.edges.equalTo(scroll.contentLayoutGuide)
                $0.width.equalTo(scroll.frameLayoutGuide)
            }
        }

        // 两栏各自保持内容高度，容器只包住较高的一栏
        columns.snp.makeConstraints { $0.height.equalTo(0).priority(1) }

        NotificationCenter.default.addObserver(self, selector: #selector(handleLayoutChange), name: LayoutEnvironment.didChange, object: nil)
    }

    /// 设置页面内容并按当前模式排布
    func setContent(header: UIView?, primary: [UIView], secondary: [UIView]) {
        self.header?.removeFromSuperview()
        self.header = header
        primaryStack.removeAllArranged()
        secondaryStack.removeAllArranged()
        primary.forEach(primaryStack.addArrangedSubview)
        secondary.forEach(secondaryStack.addArrangedSubview)
        appliedMode = nil
        applyLayout()
    }

    /// 布局模式变化后的钩子（如调整评分环尺寸）
    func layoutModeDidChange() {}

    func scrollToTop() {
        for scroll in [mainScroll, topScroll, bottomScroll] {
            scroll.setContentOffset(.zero, animated: false)
        }
    }

    @objc private func handleLayoutChange() {
        applyLayout()
        layoutModeDidChange()
    }

    private func applyLayout() {
        guard isViewLoaded, appliedMode != mode else { return }
        appliedMode = mode

        mainStack.removeAllArranged()
        topStack.removeAllArranged()
        bottomStack.removeAllArranged()
        primaryStack.removeFromSuperview()
        secondaryStack.removeFromSuperview()
        columns.subviews.forEach { $0.removeFromSuperview() }

        let isTent = mode == .tent
        mainScroll.isHidden = isTent
        topScroll.isHidden = !isTent
        bottomScroll.isHidden = !isTent

        switch mode {
        case .compact:
            if let header {
                mainStack.addArrangedSubview(header)
                mainStack.setCustomSpacing(20, after: header)
            }
            mainStack.addArrangedSubview(primaryStack)
            mainStack.setCustomSpacing(PG.Metric.stackSpacing, after: primaryStack)
            mainStack.addArrangedSubview(secondaryStack)

        case .expanded, .book:
            if let header {
                mainStack.addArrangedSubview(header)
                mainStack.setCustomSpacing(22, after: header)
            }
            mainStack.addArrangedSubview(columns)
            columns.addSubview(primaryStack)
            columns.addSubview(secondaryStack)
            primaryStack.snp.remakeConstraints {
                $0.top.leading.equalToSuperview()
                $0.bottom.lessThanOrEqualToSuperview()
            }
            secondaryStack.snp.remakeConstraints {
                $0.top.trailing.equalToSuperview()
                $0.bottom.lessThanOrEqualToSuperview()
            }
            if mode == .book {
                primaryStack.snp.makeConstraints { $0.trailing.equalTo(view.snp.centerX).offset(-PG.Metric.hingeGap / 2) }
                secondaryStack.snp.makeConstraints { $0.leading.equalTo(view.snp.centerX).offset(PG.Metric.hingeGap / 2) }
            } else {
                secondaryStack.snp.makeConstraints {
                    $0.leading.equalTo(primaryStack.snp.trailing).offset(22)
                    $0.width.equalTo(primaryStack)
                }
            }

        case .tent:
            if let header {
                topStack.addArrangedSubview(header)
                topStack.setCustomSpacing(16, after: header)
            }
            topStack.addArrangedSubview(primaryStack)
            bottomStack.addArrangedSubview(secondaryStack)
        }
        view.setNeedsLayout()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyLayout()
        updateMargins()
    }

    private func updateMargins() {
        let safe = view.safeAreaInsets
        let base: CGFloat
        switch mode {
        case .compact: base = 20
        case .expanded, .tent: base = 32
        case .book: base = 26
        }
        let centered = max(0, (view.bounds.width - Self.maxContentWidth) / 2)
        let leading = max(base + safe.left, centered)
        let trailing = max(base + safe.right, centered)
        let top = safe.top + 18
        let bottom = bottomChromeInset + 20

        setMargins(mainStack, NSDirectionalEdgeInsets(top: top, leading: leading, bottom: bottom, trailing: trailing))
        setMargins(topStack, NSDirectionalEdgeInsets(top: top, leading: leading, bottom: 16, trailing: trailing))
        setMargins(bottomStack, NSDirectionalEdgeInsets(top: 16, leading: leading, bottom: bottom, trailing: trailing))
    }

    private func setMargins(_ stack: UIStackView, _ margins: NSDirectionalEdgeInsets) {
        if stack.directionalLayoutMargins != margins {
            stack.directionalLayoutMargins = margins
        }
    }
}
