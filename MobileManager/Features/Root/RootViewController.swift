//
//  RootViewController.swift
//  MobileManager
//
//  承载五个 Tab 页与底部标签栏，负责布局模式检测、折页观察与付费墙弹出。
//

import UIKit
import SnapKit

final class RootViewController: UIViewController, AppRouting {

    private let tabBar = PGTabBar()
    private let hingeBand = HingeBandView()
    private let pages: [AppTab: AdaptivePageViewController] = [
        .home: HomeViewController(),
        .battery: BatteryViewController(),
        .clean: CleanViewController(),
        .monitor: MonitorViewController(),
        .me: MeViewController(),
    ]
    private var selectedTab: AppTab = .home
    private var tabBarFullLeading: Constraint?
    private var tabBarHalfLeading: Constraint?

    override var shouldAutomaticallyForwardAppearanceMethods: Bool { false }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = PG.Color.screen
        AppRouter.shared = self

        for tab in AppTab.allCases {
            guard let page = pages[tab] else { continue }
            addChild(page)
            view.addSubview(page.view)
            page.view.snp.makeConstraints { $0.edges.equalToSuperview() }
            page.didMove(toParent: self)
            page.view.isHidden = tab != selectedTab
        }

        view.addSubview(hingeBand)
        view.addSubview(tabBar)
        tabBar.snp.makeConstraints {
            $0.trailing.bottom.equalToSuperview()
            tabBarFullLeading = $0.leading.equalToSuperview().constraint
            tabBarHalfLeading = $0.leading.equalTo(view.snp.centerX).constraint
            $0.top.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(-PG.Metric.tabBarContent)
        }
        tabBarHalfLeading?.deactivate()
        tabBar.onSelect = { [weak self] tab in self?.select(tab) }

        HingeObserver.install(on: view)
        NotificationCenter.default.addObserver(self, selector: #selector(layoutModeChanged), name: LayoutEnvironment.didChange, object: nil)
        applyDebugLaunchArguments()
    }

    /// 调试启动参数：`-pgTab clean -pgMode book`，便于逐页截图验收
    private func applyDebugLaunchArguments() {
        #if DEBUG
        let defaults = UserDefaults.standard
        if let mode = defaults.string(forKey: "pgMode").flatMap(LayoutMode.init(rawValue:)) {
            LayoutEnvironment.shared.previewOverride = mode
        }
        if let name = defaults.string(forKey: "pgTab"),
           let tab = AppTab.allCases.first(where: { "\($0)" == name }) {
            DispatchQueue.main.async { self.select(tab) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            switch defaults.string(forKey: "pgPresent") {
            case "result":
                self.select(.clean)
                (self.pages[.clean] as? CleanViewController)?.debugShowResult()
            case "success":
                self.select(.clean)
                (self.pages[.clean] as? CleanViewController)?.debugShowSuccess()
            case "select":
                AppState.shared.markScanned()
                let select = CleanSelectViewController(category: .similar)
                select.modalPresentationStyle = .fullScreen
                self.present(select, animated: false)
            case "paywall":
                self.presentPaywall(.cleanupQuota(selected: 30, remaining: 20), from: nil, onUnlock: nil)
            default:
                break
            }
        }
        #endif
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        pages[selectedTab]?.beginAppearanceTransition(true, animated: animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        pages[selectedTab]?.endAppearanceTransition()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        pages[selectedTab]?.beginAppearanceTransition(false, animated: animated)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        pages[selectedTab]?.endAppearanceTransition()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        LayoutEnvironment.shared.update(size: view.bounds.size, traits: traitCollection)
        let chrome = PG.Metric.tabBarContent + view.safeAreaInsets.bottom
        pages.values.forEach { $0.bottomChromeInset = chrome }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            LayoutEnvironment.shared.update(size: size, traits: self.traitCollection)
        })
    }

    @objc private func layoutModeChanged() {
        let mode = LayoutEnvironment.shared.mode
        hingeBand.setMode(mode)
        if mode == .book {
            tabBarFullLeading?.deactivate()
            tabBarHalfLeading?.activate()
            tabBar.setHorizontalPadding(leading: PG.Metric.hingeBand / 2 + 8, trailing: 12)
        } else {
            tabBarHalfLeading?.deactivate()
            tabBarFullLeading?.activate()
            tabBar.setHorizontalPadding(leading: mode == .compact ? 8 : 60, trailing: mode == .compact ? 8 : 60)
        }
        UIView.animate(withDuration: 0.25) { self.view.layoutIfNeeded() }
    }

    // MARK: - AppRouting

    func select(_ tab: AppTab) {
        presentedViewController?.dismiss(animated: true)
        guard tab != selectedTab, let current = pages[selectedTab], let next = pages[tab] else { return }
        current.beginAppearanceTransition(false, animated: false)
        next.beginAppearanceTransition(true, animated: false)
        current.view.isHidden = true
        next.view.isHidden = false
        current.endAppearanceTransition()
        next.endAppearanceTransition()
        selectedTab = tab
        tabBar.setSelected(tab)
        Haptics.selection()
    }

    func presentPaywall(_ reason: PaywallReason, from presenter: UIViewController?, onUnlock: (() -> Void)?) {
        let paywall = PaywallViewController(reason: reason, purchaseService: SimulatedPurchaseService())
        paywall.onUnlock = onUnlock
        var host: UIViewController = presenter ?? self
        while let presented = host.presentedViewController { host = presented }
        host.present(paywall, animated: false)
    }
}

/// 半折时标示折痕区域：只是一条极淡的渐变带，此区域内不放可点控件
final class HingeBandView: UIView {

    private let gradient = GradientView(colors: [])

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isHidden = true
        addSubview(gradient)
        gradient.snp.makeConstraints { $0.edges.equalToSuperview() }
        let clear = UIColor(white: 1, alpha: 0)
        gradient.setColors([clear, UIColor(white: 1, alpha: 0.045), UIColor(white: 1, alpha: 0.07), UIColor(white: 1, alpha: 0.045), clear])
        gradient.gradientLayer.locations = [0, 0.4, 0.5, 0.6, 1]
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setMode(_ mode: LayoutMode) {
        guard let superview else { return }
        isHidden = !mode.isHalfFolded
        snp.remakeConstraints {
            if mode == .book {
                $0.top.bottom.centerX.equalToSuperview()
                $0.width.equalTo(PG.Metric.hingeBand)
                gradient.gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
                gradient.gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
            } else {
                $0.leading.trailing.centerY.equalToSuperview()
                $0.height.equalTo(PG.Metric.hingeBand)
                gradient.gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
                gradient.gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
            }
        }
        superview.setNeedsLayout()
    }
}
