//
//  PaywallViewController.swift
//  MobileManager
//
//  付费墙 Premium（画板 06 / DUO 10）：毛玻璃遮罩 + Sheet。
//  - compact：底部 Sheet，最高 88%
//  - expanded：居中卡片
//  - book：只出现在右半屏（操作区），不跨折痕
//  - tent：限制在下半屏高度内
//

import UIKit
import SnapKit

final class PaywallViewController: UIViewController {

    var onUnlock: (() -> Void)?

    private let reason: PaywallReason
    private let purchaseService: PurchaseServicing
    private var selectedPlan: SubscriptionPlan = .yearly

    private let dimView = UIView()
    private let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let sheet = UIView()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView(axis: .vertical)
    private let closeButton = ExpandedHitButton(type: .system)
    private let ctaButton = PrimaryButton(title: "", fontSize: 15, height: 50, radius: 15)
    private let restoreButton = ExpandedHitButton(type: .system)
    private let termsLabel = UILabel(font: PG.Font.regular(10.5), color: PG.Color.t3, lines: 0, alignment: .center)
    private var planViews: [SubscriptionPlan: PlanOptionView] = [:]
    private var contentBottomConstraint: Constraint?
    private var isClosing = false

    init(reason: PaywallReason, purchaseService: PurchaseServicing) {
        self.reason = reason
        self.purchaseService = purchaseService
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        blurView.alpha = 0.85
        view.addSubview(blurView)
        blurView.snp.makeConstraints { $0.edges.equalToSuperview() }
        dimView.backgroundColor = UIColor(white: 0, alpha: 0.6)
        view.addSubview(dimView)
        dimView.snp.makeConstraints { $0.edges.equalToSuperview() }
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(closeTapped)))
        dimView.isAccessibilityElement = true
        dimView.accessibilityLabel = "关闭付费页"
        dimView.accessibilityTraits = .button

        sheet.backgroundColor = PG.Color.sheet
        sheet.layer.borderWidth = 1
        sheet.layer.borderColor = PG.Color.gold.withAlphaComponent(0.25).cgColor
        sheet.layer.cornerCurve = .continuous
        sheet.clipsToBounds = true
        sheet.accessibilityViewIsModal = true
        view.addSubview(sheet)

        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        sheet.addSubview(scrollView)
        scrollView.snp.makeConstraints { $0.edges.equalToSuperview() }
        scrollView.addSubview(contentStack)
        contentStack.isLayoutMarginsRelativeArrangement = true
        contentStack.snp.makeConstraints {
            $0.edges.equalTo(scrollView.contentLayoutGuide)
            $0.width.equalTo(scrollView.frameLayoutGuide)
        }
        // 低于文字的抗压缩优先级：内容超高时滚动，而不是压扁标签
        scrollView.snp.makeConstraints { $0.height.equalTo(contentStack).priority(749) }

        buildContent()
        setupCloseButton()

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        sheet.addGestureRecognizer(pan)

        NotificationCenter.default.addObserver(self, selector: #selector(applyLayout), name: LayoutEnvironment.didChange, object: nil)
        select(.yearly)
        applyLayout()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateIn()
    }

    override func accessibilityPerformEscape() -> Bool {
        close()
        return true
    }

    // MARK: - 内容

    private func buildContent() {
        let grabber = UIView()
        grabber.backgroundColor = UIColor(white: 1, alpha: 0.18)
        grabber.layer.cornerRadius = 2.5
        let grabberRow = UIView()
        grabberRow.addSubview(grabber)
        grabber.snp.makeConstraints {
            $0.top.bottom.centerX.equalToSuperview()
            $0.width.equalTo(40)
            $0.height.equalTo(5)
        }
        grabberRow.isAccessibilityElement = false

        let crown = GradientView(colors: PG.Gradient.gold)
        crown.layer.cornerRadius = 14
        crown.layer.cornerCurve = .continuous
        let crownEmoji = UILabel("👑", font: .systemFont(ofSize: 21), alignment: .center)
        crown.addSubview(crownEmoji)
        crownEmoji.snp.makeConstraints { $0.center.equalToSuperview() }
        crown.snp.makeConstraints { $0.size.equalTo(44) }
        let crownShadow = UIView()
        crownShadow.layer.shadowColor = PG.Color.gold.cgColor
        crownShadow.layer.shadowOpacity = 0.35
        crownShadow.layer.shadowRadius = 12
        crownShadow.layer.shadowOffset = CGSize(width: 0, height: 8)
        crownShadow.addSubview(crown)
        crown.snp.makeConstraints { $0.edges.equalToSuperview() }

        let title = UILabel("PhoneGuard Premium", font: PG.Font.heavy(18))
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.7
        title.accessibilityTraits = .header
        let subtitle = UILabel("解锁全部守护能力 · \(SubscriptionPlan.trialDays) 天免费试用", font: PG.Font.regular(11.5), color: PG.Color.t2, lines: 2)
        let heroTexts = UIStackView(axis: .vertical, spacing: 2, views: [title, subtitle])
        let hero = UIStackView(axis: .horizontal, spacing: 12, alignment: .center, views: [crownShadow, heroTexts])
        let heroRow = UIView()
        heroRow.addSubview(hero)
        hero.snp.makeConstraints {
            $0.top.leading.bottom.equalToSuperview()
            $0.trailing.equalToSuperview().inset(44)
        }

        let benefits = UIStackView(axis: .vertical, spacing: 0, views: [
            "无限相册清理（免费版每日 \(AppState.freeDailyLimit) 项）",
            "完整 30 天电池历史与换电预测",
            "性能压力测试 · 硬件健康报告",
            "无广告 · 支持家人共享",
        ].map(benefitRow))

        let plans = UIStackView(axis: .vertical, spacing: 10)
        for plan in SubscriptionPlan.allCases {
            let option = PlanOptionView(plan: plan)
            option.addAction(UIAction { [weak self] _ in self?.select(plan) }, for: .touchUpInside)
            planViews[plan] = option
            plans.addArrangedSubview(option)
        }

        ctaButton.addAction(UIAction { [weak self] _ in self?.purchase() }, for: .touchUpInside)

        var footer: [UIView] = []
        if let message = reason.message {
            let reasonLabel = UILabel(message, font: PG.Font.semibold(11.5), color: PG.Color.gold, lines: 0, alignment: .center)
            footer.append(reasonLabel)
        }
        footer.append(termsLabel)

        restoreButton.setAttributedTitle(NSAttributedString(string: "恢复购买", attributes: [
            .font: PG.Font.medium(11),
            .foregroundColor: PG.Color.t2,
            .underlineStyle: NSUnderlineStyle.single.rawValue,
        ]), for: .normal)
        restoreButton.addAction(UIAction { [weak self] _ in self?.restore() }, for: .touchUpInside)
        let restoreRow = UIStackView(axis: .horizontal, spacing: 2, alignment: .center, views: [
            UILabel("已订阅？", font: PG.Font.regular(11), color: PG.Color.t3),
            restoreButton,
        ])
        footer.append(CenteredContainer(restoreRow))
        let footerStack = UIStackView(axis: .vertical, spacing: 6, views: footer)

        contentStack.addArrangedSubview(grabberRow)
        contentStack.setCustomSpacing(14, after: grabberRow)
        contentStack.addArrangedSubview(heroRow)
        contentStack.setCustomSpacing(10, after: heroRow)
        contentStack.addArrangedSubview(benefits)
        contentStack.setCustomSpacing(14, after: benefits)
        contentStack.addArrangedSubview(plans)
        contentStack.setCustomSpacing(14, after: plans)
        contentStack.addArrangedSubview(ctaButton)
        contentStack.setCustomSpacing(12, after: ctaButton)
        contentStack.addArrangedSubview(footerStack)
    }

    private func benefitRow(_ text: String) -> UIView {
        let check = UILabel("✓", font: PG.Font.heavy(13), color: PG.Color.mint)
        check.setContentHuggingPriority(.required, for: .horizontal)
        let label = UILabel(text, font: PG.Font.regular(13), lines: 2)
        let row = UIStackView(axis: .horizontal, spacing: 9, alignment: .center, views: [check, label])
        let container = UIView()
        container.addSubview(row)
        row.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 5, left: 0, bottom: 5, right: 0)) }
        container.isAccessibilityElement = true
        container.accessibilityLabel = text
        return container
    }

    private func setupCloseButton() {
        closeButton.setTitle("✕", for: .normal)
        closeButton.titleLabel?.font = PG.Font.semibold(14)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor(white: 1, alpha: 0.12)
        closeButton.layer.cornerRadius = 18
        closeButton.accessibilityLabel = "关闭"
        closeButton.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)
        sheet.addSubview(closeButton)
        closeButton.snp.makeConstraints {
            $0.top.equalToSuperview().inset(12)
            $0.trailing.equalTo(sheet.safeAreaLayoutGuide).inset(14)
            $0.size.equalTo(36)
        }
    }

    private func select(_ plan: SubscriptionPlan) {
        if plan != selectedPlan { Haptics.selection() }
        selectedPlan = plan
        planViews.forEach { $0.value.isSelected = $0.key == plan }
        ctaButton.title = plan.callToAction
        termsLabel.text = plan.terms + "\n不设周订阅陷阱，明码标价"
    }

    // MARK: - 布局

    @objc private func applyLayout() {
        let mode = LayoutEnvironment.shared.mode
        let safeBottom = view.safeAreaInsets.bottom
        let horizontal: CGFloat = mode == .book ? 18 : 22
        let bottom: CGFloat = mode == .expanded ? 22 : max(28, safeBottom + 12)
        // 贴边的面板要避开外屏右侧的状态栏区等安全区
        let safe = view.safeAreaInsets
        let leading = horizontal + (mode == .compact || mode == .tent ? safe.left : 0)
        let trailing = horizontal + (mode == .expanded ? 0 : safe.right)
        contentStack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: leading, bottom: bottom, trailing: trailing)

        sheet.snp.remakeConstraints {
            switch mode {
            case .compact:
                $0.leading.equalToSuperview().offset(-1)
                $0.trailing.bottom.equalToSuperview().offset(1)
                $0.height.lessThanOrEqualToSuperview().multipliedBy(0.88)
            case .expanded:
                $0.center.equalToSuperview()
                $0.width.equalTo(500).priority(.high)
                $0.width.lessThanOrEqualToSuperview().offset(-48)
                $0.height.lessThanOrEqualToSuperview().offset(-90)
            case .book:
                $0.leading.equalTo(view.snp.centerX).offset(PG.Metric.hingeBand / 2)
                $0.trailing.bottom.equalToSuperview().offset(1)
                $0.height.lessThanOrEqualToSuperview().multipliedBy(0.78)
            case .tent:
                $0.leading.equalToSuperview().offset(-1)
                $0.trailing.bottom.equalToSuperview().offset(1)
                $0.height.lessThanOrEqualTo(view.snp.height).multipliedBy(0.5).offset(-PG.Metric.hingeBand / 2)
            }
        }

        switch mode {
        case .compact, .tent:
            sheet.layer.cornerRadius = 34
            sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        case .expanded:
            sheet.layer.cornerRadius = 30
            sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        case .book:
            sheet.layer.cornerRadius = 30
            sheet.layer.maskedCorners = [.layerMinXMinYCorner]
        }
        view.setNeedsLayout()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        applyLayout()
    }

    // MARK: - 动画

    private func animateIn() {
        view.layoutIfNeeded()
        let isCard = LayoutEnvironment.shared.mode == .expanded
        dimView.alpha = 0
        blurView.alpha = 0
        sheet.transform = isCard ? CGAffineTransform(scaleX: 0.94, y: 0.94) : CGAffineTransform(translationX: 0, y: sheet.bounds.height + 40)
        sheet.alpha = isCard ? 0 : 1
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0.3) {
            self.dimView.alpha = 1
            self.blurView.alpha = 0.85
            self.sheet.transform = .identity
            self.sheet.alpha = 1
        }
        UIAccessibility.post(notification: .screenChanged, argument: sheet)
    }

    private func close(completion: (() -> Void)? = nil) {
        guard !isClosing else { return }
        isClosing = true
        let isCard = LayoutEnvironment.shared.mode == .expanded
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseIn, animations: {
            self.dimView.alpha = 0
            self.blurView.alpha = 0
            if isCard {
                self.sheet.alpha = 0
                self.sheet.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
            } else {
                self.sheet.transform = CGAffineTransform(translationX: 0, y: self.sheet.bounds.height + 40)
            }
        }, completion: { _ in
            self.dismiss(animated: false, completion: completion)
        })
    }

    @objc private func closeTapped() {
        close()
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard LayoutEnvironment.shared.mode != .expanded else { return }
        let translation = max(0, gesture.translation(in: view).y)
        switch gesture.state {
        case .changed:
            if scrollView.contentOffset.y <= 0 {
                sheet.transform = CGAffineTransform(translationX: 0, y: translation)
            }
        case .ended, .cancelled:
            if translation > 120 || gesture.velocity(in: view).y > 900 {
                close()
            } else {
                UIView.animate(withDuration: 0.25) { self.sheet.transform = .identity }
            }
        default:
            break
        }
    }

    // MARK: - 购买

    private func purchase() {
        let plan = selectedPlan
        ctaButton.isLoading = true
        Task {
            do {
                try await purchaseService.purchase(plan)
                unlock(plan: plan, message: plan.activationMessage + "（演示模拟）")
            } catch {
                ctaButton.isLoading = false
                Toast.show("购买未完成，请稍后重试")
            }
        }
    }

    private func restore() {
        restoreButton.isEnabled = false
        Task {
            do {
                if let plan = try await purchaseService.restore(preferred: selectedPlan) {
                    unlock(plan: plan, message: "已恢复购买 · Premium 已激活（演示模拟）")
                } else {
                    restoreButton.isEnabled = true
                    Toast.show("未找到可恢复的购买记录")
                }
            } catch {
                restoreButton.isEnabled = true
                Toast.show("恢复购买失败，请稍后重试")
            }
        }
    }

    private func unlock(plan: SubscriptionPlan, message: String) {
        AppState.shared.activate(plan: plan)
        Haptics.success()
        let onUnlock = onUnlock
        close {
            Toast.show(message)
            onUnlock?()
        }
    }
}

/// 订阅方案选项
private final class PlanOptionView: UIControl {

    /// 边框画在子视图上：CALayer 的 border 总是盖在子层之上，会划穿角标
    private let frameView = UIView()
    private let radio = UIView()
    private let radioDot = UIView()
    private let plan: SubscriptionPlan

    init(plan: SubscriptionPlan) {
        self.plan = plan
        super.init(frame: .zero)
        frameView.isUserInteractionEnabled = false
        frameView.layer.cornerRadius = 16
        frameView.layer.cornerCurve = .continuous
        frameView.layer.borderWidth = 1.5
        addSubview(frameView)
        frameView.snp.makeConstraints { $0.edges.equalToSuperview() }
        isAccessibilityElement = true
        accessibilityLabel = "\(plan.title)，\(plan.price)，\(plan.priceNote)，\(plan.detail)"

        radio.layer.cornerRadius = 10
        radio.layer.borderWidth = 1.5
        radio.isUserInteractionEnabled = false
        radio.snp.makeConstraints { $0.size.equalTo(20) }
        radioDot.backgroundColor = PG.Color.mint
        radioDot.layer.cornerRadius = 6
        radio.addSubview(radioDot)
        radioDot.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.size.equalTo(12)
        }

        let name = UILabel(plan.title, font: PG.Font.bold(14))
        let detail = UILabel(plan.detail, font: PG.Font.regular(11), color: PG.Color.t2)
        detail.adjustsFontSizeToFitWidth = true
        detail.minimumScaleFactor = 0.85
        let texts = UIStackView(axis: .vertical, spacing: 3, views: [name, detail])
        let price = UILabel(plan.price, font: PG.Font.heavy(16), alignment: .right)
        let per = UILabel(plan.priceNote, font: PG.Font.regular(10), color: PG.Color.t3, alignment: .right)
        let prices = UIStackView(axis: .vertical, spacing: 2, alignment: .trailing, views: [price, per])
        prices.setContentCompressionResistancePriority(.required, for: .horizontal)
        prices.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView(axis: .horizontal, spacing: 12, alignment: .center, views: [radio, texts, prices])
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 13, left: 14, bottom: 13, right: 14)) }

        if let badgeText = plan.badge {
            clipsToBounds = false
            let badge = PaddedLabel(text: badgeText, font: PG.Font.bold(10), color: PG.Color.onMint, background: PG.Color.mint)
            badge.layer.cornerRadius = 8
            addSubview(badge)
            badge.snp.makeConstraints {
                $0.centerY.equalTo(snp.top)
                $0.trailing.equalToSuperview().inset(12)
            }
        }
        updateAppearance()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    private func updateAppearance() {
        frameView.layer.borderColor = (isSelected ? PG.Color.mint : PG.Color.line).cgColor
        frameView.backgroundColor = isSelected ? PG.Color.mint.withAlphaComponent(0.06).composited(over: PG.Color.sheet) : PG.Color.card
        radio.layer.borderColor = (isSelected ? PG.Color.mint : PG.Color.t3).cgColor
        radioDot.isHidden = !isSelected
        accessibilityTraits = isSelected ? [.button, .selected] : .button
    }
}
