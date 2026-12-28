//
//  HomeViewController.swift
//  MobileManager
//
//  健康仪表盘（画板 01）：评分环 + 三项指标 → 健康建议，形成「看分 → 行动」闭环。
//

import UIKit
import SnapKit

final class HomeViewController: AdaptivePageViewController {

    private let bellButton = SideIconButton(emoji: "🔔", accessibilityLabel: "通知")
    private lazy var header = PageHeaderView(title: "健康", subtitle: Format.homeDateLine(), accessory: bellButton)
    private let ring = ScoreRingView(diameter: 132)
    private let batteryCard = QuickStatCard(icon: "🔋", caption: "电池健康", color: PG.Color.green)
    private let cleanCard = QuickStatCard(icon: "🧹", caption: "可清理", color: PG.Color.cyan)
    private let cpuCard = QuickStatCard(icon: "⚡", caption: "CPU 负载", color: PG.Color.purple)
    private lazy var cleanSuggestion = SuggestionRow(icon: "🧹", tint: PG.Color.mint, title: "", subtitle: "", action: "立即清理")

    override func viewDidLoad() {
        super.viewDidLoad()

        bellButton.addAction(UIAction { _ in Toast.show("暂无新通知") }, for: .touchUpInside)
        _ = SystemMetricsService.shared.sampleCPUUsage()

        let scoreCard = CardView(padding: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18), radius: PG.Metric.radiusScore)
        scoreCard.applyTintedBackground(PG.Color.mint.withAlphaComponent(0.09), borderColor: PG.Color.mint.withAlphaComponent(0.2))
        scoreCard.contentStack.alignment = .center
        ring.configure(score: DemoData.healthScore, caption: "良好 · 较上周 +\(DemoData.healthScoreDelta)")
        let chip = ChipView("🛡️ 综合健康评分")
        let breakdown = UILabel(
            "电池 \(DemoData.batteryScore) · 存储 \(DemoData.storageScore) · 处理器 \(DemoData.processorScore)",
            font: PG.Font.caption, color: PG.Color.t3, alignment: .center
        )
        scoreCard.add(chip, ring, breakdown)
        scoreCard.contentStack.setCustomSpacing(10, after: chip)
        scoreCard.contentStack.setCustomSpacing(10, after: ring)

        batteryCard.setValue("\(DemoData.batteryHealthPercent)%")
        batteryCard.addAction(UIAction { _ in AppRouter.shared?.select(.battery) }, for: .touchUpInside)
        cleanCard.addAction(UIAction { _ in AppRouter.shared?.select(.clean) }, for: .touchUpInside)
        cpuCard.addAction(UIAction { _ in AppRouter.shared?.select(.monitor) }, for: .touchUpInside)
        let quickGrid = UIStackView(axis: .horizontal, spacing: 10, distribution: .fillEqually, views: [batteryCard, cleanCard, cpuCard])

        cleanSuggestion.actionButton.addAction(UIAction { _ in AppRouter.shared?.select(.clean) }, for: .touchUpInside)
        let batterySuggestion = SuggestionRow(
            icon: "🔋", tint: PG.Color.amber,
            title: "电池循环 \(DemoData.batteryCycles) 次", subtitle: "建议开启 20–80% 充电提醒",
            action: "查看"
        )
        batterySuggestion.actionButton.addAction(UIAction { _ in AppRouter.shared?.select(.battery) }, for: .touchUpInside)
        let cpuSuggestion = SuggestionRow(
            icon: "⚡", tint: PG.Color.purple,
            title: "CPU 温度正常，性能良好", subtitle: "近 24 小时无降频记录，热状态稳定",
            action: "查看"
        )
        cpuSuggestion.actionButton.addAction(UIAction { _ in AppRouter.shared?.select(.monitor) }, for: .touchUpInside)
        let suggestions = ListCardView()
        suggestions.setRows([cleanSuggestion, batterySuggestion, cpuSuggestion])

        setContent(
            header: header,
            primary: [scoreCard, quickGrid],
            secondary: [SectionTitleView("健康建议", topPadding: 3), suggestions]
        )
        layoutModeDidChange()
        refresh()
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: AppState.didChange, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        header.subtitleLabel.text = Format.homeDateLine()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        refresh()
        // CPU 使用率需要两次采样的差值，首次出现时间隔太短，稍后再取一次
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.refresh() }
    }

    override func layoutModeDidChange() {
        switch mode {
        case .compact: ring.setDiameter(132)
        case .expanded: ring.setDiameter(160)
        case .book, .tent: ring.setDiameter(150)
        }
    }

    @objc private func refresh() {
        let state = AppState.shared
        let compact = Format.compactSize(mb: state.reclaimableMB)
        cleanCard.setValue(compact.value, unit: compact.unit)

        if state.reclaimableMB > 0 {
            cleanSuggestion.titleLabel.text = "相册可释放 \(Format.size(mb: state.reclaimableMB))"
            cleanSuggestion.subtitleLabel.text = "\(state.reclaimableCount) 项待清理"
        } else {
            cleanSuggestion.titleLabel.text = "相册已清理干净"
            cleanSuggestion.subtitleLabel.text = "建议每周扫描一次，保持存储健康"
        }

        if let usage = SystemMetricsService.shared.sampleCPUUsage() {
            cpuCard.setValue(Format.percent(usage))
        } else if cpuCard.accessibilityLabel == nil {
            cpuCard.setValue("—")
        }
    }
}
