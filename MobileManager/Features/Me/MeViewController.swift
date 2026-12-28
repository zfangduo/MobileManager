//
//  MeViewController.swift
//  MobileManager
//
//  我的 · 订阅与账户（画板 10）。订阅后按所选方案显示「年度订阅 / 月度订阅 / 终身买断」。
//

import UIKit
import SnapKit

final class MeViewController: AdaptivePageViewController {

    private let planChip = ChipView("免费版")
    private let bannerTitle = UILabel(font: PG.Font.heavy(14), color: PG.Color.gold, lines: 2)
    private let bannerSubtitle = UILabel(font: PG.Font.regular(11), color: PG.Color.t2, lines: 2)
    private let bannerButtonLabel = UILabel(font: PG.Font.bold(12), color: PG.Color.onGold)
    private let banner = UIControl()
    private let bannerGradient = GradientView(colors: [])
    private let historyRow = MenuRow(icon: "🔋", title: "电池历史记录", detail: "🔒 Premium")
    private let settingsButton = SideIconButton(emoji: "⚙️", accessibilityLabel: "设置")

    override func viewDidLoad() {
        super.viewDidLoad()

        settingsButton.showsMenuAsPrimaryAction = true
        settingsButton.menu = makeSettingsMenu()
        let header = PageHeaderView(title: "我的", subtitle: nil, accessory: settingsButton)

        let profileCard = CardView(padding: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        let avatar = GradientView(colors: PG.Gradient.mint)
        avatar.layer.cornerRadius = 22
        avatar.layer.cornerCurve = .continuous
        avatar.clipsToBounds = true
        let avatarEmoji = UILabel("🛡️", font: .systemFont(ofSize: 27), alignment: .center)
        avatar.addSubview(avatarEmoji)
        avatarEmoji.snp.makeConstraints { $0.center.equalToSuperview() }
        avatar.snp.makeConstraints { $0.size.equalTo(58) }
        let name = UILabel("守护者用户", font: PG.Font.heavy(15))
        let note = UILabel("Apple ID · 数据仅存于本机", font: PG.Font.caption, color: PG.Color.t3, lines: 2)
        let texts = UIStackView(axis: .vertical, spacing: 3, views: [name, note])
        let profileRow = UIStackView(axis: .horizontal, spacing: 13, alignment: .center, views: [avatar, texts, UIView(), planChip])
        profileCard.add(profileRow)

        setupBanner()

        let menu = ListCardView()
        let weekly = MenuRow(icon: "📊", title: "每周健康报告", detail: "周一 8:00 ›")
        weekly.addAction(UIAction { _ in Toast.show("每周一早晨推送上周健康总结") }, for: .touchUpInside)
        historyRow.addAction(UIAction { [weak self] _ in
            AppRouter.requirePremium(feature: "完整电池历史为 Premium 功能", from: self)
        }, for: .touchUpInside)
        let subscription = MenuRow(icon: "🧾", title: "订阅管理", detail: "›")
        subscription.addAction(UIAction { _ in Toast.show("订阅管理将跳转 App Store 订阅页") }, for: .touchUpInside)
        let privacy = MenuRow(icon: "🔒", title: "隐私与安全", detail: "本地处理 ›")
        privacy.addAction(UIAction { _ in Toast.show("照片分析全部本地进行，零上传") }, for: .touchUpInside)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let about = MenuRow(icon: "ℹ️", title: "关于 PhoneGuard", detail: "V\(version) ›")
        about.addAction(UIAction { _ in Toast.show("PhoneGuard V\(version) · 2026") }, for: .touchUpInside)
        menu.setRows([weekly, historyRow, subscription, privacy, about])

        let footer = UILabel("连续包年 ¥45 · 随时取消 · 支持家人共享", font: PG.Font.caption, color: PG.Color.t3, alignment: .center)

        setContent(header: header, primary: [profileCard, banner], secondary: [menu, CenteredContainer(footer, top: 4)])
        refresh()
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: AppState.didChange, object: nil)
    }

    private func setupBanner() {
        banner.layer.cornerRadius = 18
        banner.layer.cornerCurve = .continuous
        banner.layer.borderWidth = 1
        banner.clipsToBounds = true
        banner.isAccessibilityElement = true
        banner.accessibilityTraits = .button
        banner.addSubview(bannerGradient)
        bannerGradient.snp.makeConstraints { $0.edges.equalToSuperview() }

        let pill = GradientView(colors: PG.Gradient.gold)
        pill.layer.cornerRadius = 17
        pill.clipsToBounds = true
        pill.addSubview(bannerButtonLabel)
        bannerButtonLabel.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 9, left: 20, bottom: 9, right: 20)) }
        let pillRow = UIStackView(axis: .horizontal, views: [pill, UIView()])

        let stack = UIStackView(axis: .vertical, spacing: 5, views: [bannerTitle, bannerSubtitle, pillRow])
        stack.setCustomSpacing(12, after: bannerSubtitle)
        stack.isUserInteractionEnabled = false
        banner.addSubview(stack)
        stack.snp.makeConstraints { $0.edges.equalToSuperview().inset(15) }

        banner.addAction(UIAction { [weak self] _ in
            if AppState.shared.isPremium {
                Toast.show("订阅管理将跳转 App Store 订阅页")
            } else {
                AppRouter.shared?.presentPaywall(.upgrade, from: self, onUnlock: nil)
            }
        }, for: .touchUpInside)
    }

    @objc private func refresh() {
        let state = AppState.shared
        if let plan = state.plan {
            planChip.text = "👑 Premium"
            planChip.style = .gold
            bannerTitle.text = "👑 Premium 已激活 · \(plan.memberName)"
            bannerSubtitle.text = plan.memberDetail(since: state.planStart ?? Date())
            bannerButtonLabel.text = plan == .lifetime ? "查看权益" : "管理订阅"
            bannerGradient.setColors([PG.Color.gold.withAlphaComponent(0.22), PG.Color.cyan.withAlphaComponent(0.06)])
            banner.layer.borderColor = PG.Color.gold.withAlphaComponent(0.5).cgColor
            historyRow.setDetail("›")
        } else {
            planChip.text = "免费版"
            planChip.style = .mint
            bannerTitle.text = "🛡️ 升级 PhoneGuard Premium"
            bannerSubtitle.text = "无限清理 · 完整电池历史 · 压力测试 · \(SubscriptionPlan.trialDays) 天免费试用"
            bannerButtonLabel.text = "立即升级"
            bannerGradient.setColors([PG.Color.gold.withAlphaComponent(0.16), PG.Color.amber.withAlphaComponent(0.04)])
            banner.layer.borderColor = PG.Color.gold.withAlphaComponent(0.3).cgColor
            historyRow.setDetail("🔒 Premium")
        }
        banner.accessibilityLabel = [bannerTitle.text, bannerSubtitle.text, bannerButtonLabel.text].compactMap { $0 }.joined(separator: "，")
    }

    private func makeSettingsMenu() -> UIMenu {
        UIMenu(children: [
            UIDeferredMenuElement.uncached { [weak self] completion in
                completion(self?.settingsMenuElements() ?? [])
            },
        ])
    }

    private func settingsMenuElements() -> [UIMenuElement] {
        let reset = UIAction(title: "重置演示数据", subtitle: "恢复免费用户与今日 20 项额度", image: UIImage(systemName: "arrow.counterclockwise"), attributes: .destructive) { _ in
            AppState.shared.resetDemo()
            AppRouter.shared?.select(.home)
            Toast.show("已重置为免费用户演示状态")
        }
        var children: [UIMenuElement] = [reset]
        #if DEBUG
        let environment = LayoutEnvironment.shared
        let automatic = UIAction(title: "自动（跟随设备）", state: environment.previewOverride == nil ? .on : .off) { _ in
            environment.previewOverride = nil
        }
        let modes = LayoutMode.allCases.map { mode in
            UIAction(title: mode.displayName, state: environment.previewOverride == mode ? .on : .off) { _ in
                environment.previewOverride = mode
            }
        }
        children.append(UIMenu(title: "布局预览（调试）", image: UIImage(systemName: "rectangle.split.2x1"), children: [automatic] + modes))
        #endif
        return children
    }
}
