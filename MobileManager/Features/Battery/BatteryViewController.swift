//
//  BatteryViewController.swift
//  MobileManager
//
//  电池健康（画板 02）：电量壳体 + 四项数据 + 24 小时曲线；完整充电历史为 Premium 触点。
//

import UIKit
import SnapKit

final class BatteryViewController: AdaptivePageViewController {

    private let gauge = BatteryGaugeView()
    private let statusLabel = UILabel(font: PG.Font.regular(12), color: PG.Color.t2, alignment: .center)
    private let historyCard = PremiumLockCard(icon: "📈", title: "完整充电历史", subtitle: "30 天趋势 · 换电时机预测")
    private let fullToggle = PGToggle(isOn: AppState.shared.reminderFull)
    private let lowToggle = PGToggle(isOn: AppState.shared.reminderLow)

    override func viewDidLoad() {
        super.viewDidLoad()

        let side = SideIconButton(emoji: "🔋", accessibilityLabel: "电池")
        side.isUserInteractionEnabled = false
        let header = PageHeaderView(title: "电池", subtitle: "实时监测 · 低于 20% 提醒", accessory: side)

        let gaugeCard = CardView()
        let gaugeRow = CenteredContainer(gauge, top: 4)
        let cycles = StatTile(label: "预估循环")
        cycles.setValue("\(DemoData.batteryCycles)", unit: " 次")
        let capacity = StatTile(label: "电池容量")
        capacity.setValue("\(DemoData.batteryHealthPercent)%", unit: " 良好", color: PG.Color.green)
        let temperature = StatTile(label: "电池温度")
        temperature.setValue(String(format: "%.1f°C", DemoData.batteryTemperature))
        let power = StatTile(label: "充电功率")
        power.setValue("—", color: PG.Color.t3)
        let grid = UIStackView(axis: .vertical, spacing: 9, distribution: .fillEqually, views: [
            UIStackView(axis: .horizontal, spacing: 9, distribution: .fillEqually, views: [cycles, capacity]),
            UIStackView(axis: .horizontal, spacing: 9, distribution: .fillEqually, views: [temperature, power]),
        ])
        gaugeCard.add(gaugeRow, statusLabel, grid)
        gaugeCard.contentStack.setCustomSpacing(12, after: gaugeRow)
        gaugeCard.contentStack.setCustomSpacing(14, after: statusLabel)

        let curveCard = CardView()
        let curveTitle = UILabel("24 小时电量曲线", font: PG.Font.bold(13))
        let curveHeader = UIStackView(axis: .horizontal, alignment: .center, views: [curveTitle, UIView(), ChipView("正常")])
        let chart = AreaChartView(color: PG.Color.green, fillOpacity: 0.32)
        chart.points = DemoData.batteryHistory
        chart.accessibilityLabel = "24 小时电量曲线，状态正常"
        chart.snp.makeConstraints { $0.height.equalTo(84) }
        let axis = UIStackView(axis: .horizontal, distribution: .equalSpacing, views: ["0:00", "6:00", "12:00", "18:00", "现在"].map {
            UILabel($0, font: PG.Font.caption, color: PG.Color.t3)
        })
        curveCard.add(curveHeader, chart, axis)
        curveCard.contentStack.setCustomSpacing(8, after: curveHeader)
        curveCard.contentStack.setCustomSpacing(6, after: chart)

        historyCard.addAction(UIAction { [weak self] _ in
            AppRouter.requirePremium(feature: "查看完整 30 天充电历史、循环与容量趋势", from: self)
        }, for: .touchUpInside)

        fullToggle.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            AppState.shared.reminderFull = fullToggle.isOn
            Toast.show(fullToggle.isOn ? "已开启充满提醒（80%）" : "已关闭充满提醒")
        }, for: .valueChanged)
        lowToggle.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            AppState.shared.reminderLow = lowToggle.isOn
            Toast.show(lowToggle.isOn ? "已开启低电量预警（20%）" : "已关闭低电量预警")
        }, for: .valueChanged)
        fullToggle.accessibilityLabel = "充满提醒"
        lowToggle.accessibilityLabel = "低电量预警"
        let reminders = ListCardView()
        reminders.setRows([
            toggleRow(title: "充满提醒", detail: "达到 80% 时通知", toggle: fullToggle),
            toggleRow(title: "低电量预警", detail: "低于 20% 时通知", toggle: lowToggle),
        ])

        setContent(
            header: header,
            primary: [gaugeCard, curveCard],
            secondary: [historyCard, SectionTitleView("充电提醒", topPadding: 7), reminders]
        )

        refreshBattery()
        refreshPremium()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshBattery), name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshBattery), name: UIDevice.batteryStateDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshPremium), name: AppState.didChange, object: nil)
    }

    private func toggleRow(title: String, detail: String, toggle: PGToggle) -> UIView {
        let titleLabel = UILabel(title, font: PG.Font.semibold(13.5))
        let detailLabel = UILabel(detail, font: PG.Font.regular(11), color: PG.Color.t3)
        let texts = UIStackView(axis: .vertical, spacing: 3, views: [titleLabel, detailLabel])
        let row = UIStackView(axis: .horizontal, spacing: 12, alignment: .center, views: [texts, toggle])
        let container = UIView()
        container.addSubview(row)
        row.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)) }
        return container
    }

    @objc private func refreshBattery() {
        let battery = SystemMetricsService.shared.battery()
        gauge.setLevel(battery.level)
        switch battery.state {
        case .charging:
            statusLabel.text = "充电中 · 建议充到 80% 后拔下"
        case .full:
            statusLabel.text = "已充满 · 可以拔下电源"
        default:
            let hours = Double(battery.level) * DemoData.fullChargeHours
            statusLabel.text = "使用中 · 预计可用 \(Format.duration(hours: hours))"
        }
    }

    @objc private func refreshPremium() {
        historyCard.setUnlocked(AppState.shared.isPremium)
        fullToggle.isOn = AppState.shared.reminderFull
        lowToggle.isOn = AppState.shared.reminderLow
    }
}
