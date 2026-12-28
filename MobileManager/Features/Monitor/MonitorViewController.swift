//
//  MonitorViewController.swift
//  MobileManager
//
//  系统监控（画板 05）：CPU 实时面积图 + 热状态、内存与磁盘、压力测试（Premium）、设备信息。
//

import UIKit
import SnapKit

final class MonitorViewController: AdaptivePageViewController {

    private static let sampleCount = 60
    private static let chartMax: Double = 100

    private let cpuValueLabel = UILabel(font: PG.Font.heavy(40), color: PG.Color.purple)
    private let thermalChip = ChipView("", fontSize: 12, insets: UIEdgeInsets(top: 7, left: 14, bottom: 7, right: 14))
    private let chart = AreaChartView(color: PG.Color.purple, fillOpacity: 0.4)
    private let memoryDetail = UILabel(font: PG.Font.regular(11), color: PG.Color.t3)
    private let memoryValue = UILabel(font: PG.Font.bold(12.5), color: PG.Color.cyan)
    private let memoryBar = ProgressBarView(colors: PG.Gradient.memory, height: 9)
    private let diskDetail = UILabel(font: PG.Font.regular(11), color: PG.Color.t3)
    private let diskValue = UILabel(font: PG.Font.bold(12.5), color: PG.Color.amber)
    private let diskBar = ProgressBarView(colors: PG.Gradient.disk, height: 9)
    private let stressCard = PremiumLockCard(icon: "🚀", title: "性能压力测试", subtitle: "跑分 · 降频记录 · 历史对比")
    private let deviceInfo = UIStackView(axis: .vertical, spacing: 7)

    private var samples: [Double] = []
    private var hasRealSample = false
    private var timer: Timer?
    private let metrics = SystemMetricsService.shared

    override func viewDidLoad() {
        super.viewDidLoad()

        let side = SideIconButton(emoji: "⚡", accessibilityLabel: "监控")
        side.isUserInteractionEnabled = false
        let header = PageHeaderView(title: "监控", subtitle: "CPU · 内存 · 热状态实时监测", accessory: side)

        let cpuCard = CardView()
        let cpuCaption = UILabel("CPU 使用率", font: PG.Font.caption, color: PG.Color.t3)
        let cpuTexts = UIStackView(axis: .vertical, spacing: 2, views: [cpuCaption, cpuValueLabel])
        let cpuTop = UIStackView(axis: .horizontal, alignment: .bottom, views: [cpuTexts, UIView(), thermalChip])
        chart.snp.makeConstraints { $0.height.equalTo(88) }
        let axis = UIStackView(axis: .horizontal, views: [
            UILabel("60 秒前", font: PG.Font.caption, color: PG.Color.t3), UIView(),
            UILabel("现在", font: PG.Font.caption, color: PG.Color.t3),
        ])
        cpuCard.add(cpuTop, chart, axis)
        cpuCard.contentStack.setCustomSpacing(10, after: cpuTop)
        cpuCard.contentStack.setCustomSpacing(6, after: chart)

        let usageCard = CardView()
        let memoryRow = usageRow(title: "内存", detail: memoryDetail, value: memoryValue)
        let diskRow = usageRow(title: "磁盘", detail: diskDetail, value: diskValue)
        usageCard.add(memoryRow, memoryBar, diskRow, diskBar)
        usageCard.contentStack.setCustomSpacing(7, after: memoryRow)
        usageCard.contentStack.setCustomSpacing(16, after: memoryBar)
        usageCard.contentStack.setCustomSpacing(7, after: diskRow)

        stressCard.addAction(UIAction { [weak self] _ in
            AppRouter.requirePremium(feature: "运行性能压力测试 · 生成硬件健康报告", from: self)
        }, for: .touchUpInside)

        let infoCard = CardView()
        infoCard.add(deviceInfo)

        setContent(
            header: header,
            primary: [cpuCard],
            secondary: [usageCard, stressCard, SectionTitleView("设备信息", topPadding: 7), infoCard]
        )

        samples = Array(repeating: 0, count: Self.sampleCount)
        _ = metrics.sampleCPUUsage()
        refreshStaticInfo()
        refreshUsage()
        refreshThermal()
        stressCard.setUnlocked(AppState.shared.isPremium)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshThermal), name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshPremium), name: AppState.didChange, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshStaticInfo()
        startSampling()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        timer?.invalidate()
        timer = nil
    }

    private func usageRow(title: String, detail: UILabel, value: UILabel) -> UIView {
        let titleLabel = UILabel(title, font: PG.Font.semibold(12.5))
        return UIStackView(axis: .horizontal, spacing: 6, alignment: .firstBaseline, views: [titleLabel, detail, UIView(), value])
    }

    private func startSampling() {
        guard timer == nil else { return }
        tick()
        let timer = Timer(timeInterval: 0.9, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        if let usage = metrics.sampleCPUUsage() {
            if !hasRealSample {
                samples = Array(repeating: usage, count: Self.sampleCount)
                hasRealSample = true
            }
            samples.append(usage)
            samples.removeFirst(max(0, samples.count - Self.sampleCount))
            let text = NSMutableAttributedString(string: "\(Int(usage.rounded()))", attributes: [.font: PG.Font.heavy(40)])
            text.append(NSAttributedString(string: "%", attributes: [.font: PG.Font.heavy(16)]))
            cpuValueLabel.attributedText = text
            cpuValueLabel.accessibilityLabel = "CPU 使用率 \(Int(usage.rounded()))%"
        } else if cpuValueLabel.attributedText == nil {
            cpuValueLabel.text = "—"
        }
        chart.setValues(samples, maxValue: Self.chartMax)
        chart.accessibilityLabel = "最近 60 秒 CPU 使用率曲线"
        refreshUsage()
    }

    private func refreshUsage() {
        let memory = metrics.memoryUsage()
        memoryDetail.text = "\(Format.gigabytes(bytes: memory.usedBytes)) / \(Format.gigabytes(bytes: memory.totalBytes)) GB"
        memoryValue.text = Format.percent(memory.fraction * 100)
        memoryBar.progress = memory.fraction

        let disk = metrics.diskUsage()
        diskDetail.text = "\(Format.gigabytes(bytes: disk.usedBytes, fractionDigits: 0)) / \(Format.gigabytes(bytes: disk.totalBytes, fractionDigits: 0)) GB 已用"
        diskValue.text = Format.percent(disk.fraction * 100)
        diskBar.progress = disk.fraction
    }

    @objc private func refreshThermal() {
        let level = metrics.thermalLevel
        thermalChip.text = level.title
        switch level {
        case .normal: thermalChip.style = .mint
        case .fair: thermalChip.style = .warn
        case .serious, .critical: thermalChip.style = .danger
        }
    }

    @objc private func refreshPremium() {
        stressCard.setUnlocked(AppState.shared.isPremium)
    }

    private func refreshStaticInfo() {
        var rows: [(String, String)] = [
            ("机型", "\(UIDevice.current.model) · \(metrics.modelIdentifier)"),
            ("系统", metrics.systemVersion),
            ("CPU", "\(metrics.processorCount) 核"),
            ("运行内存", metrics.physicalMemoryText),
        ]
        if let screen = view.window?.windowScene?.screen {
            let pixels = screen.nativeBounds.size
            rows.append(("分辨率", "\(Int(max(pixels.width, pixels.height))) × \(Int(min(pixels.width, pixels.height)))"))
        }
        deviceInfo.removeAllArranged()
        for (key, value) in rows {
            let keyLabel = UILabel(key, font: PG.Font.regular(12), color: PG.Color.t3)
            let valueLabel = UILabel(value, font: PG.Font.semibold(12), alignment: .right)
            valueLabel.adjustsFontSizeToFitWidth = true
            valueLabel.minimumScaleFactor = 0.8
            let row = UIStackView(axis: .horizontal, spacing: 12, views: [keyLabel, valueLabel])
            keyLabel.setContentHuggingPriority(.required, for: .horizontal)
            row.isAccessibilityElement = true
            row.accessibilityLabel = "\(key) \(value)"
            deviceInfo.addArrangedSubview(row)
        }
    }
}
