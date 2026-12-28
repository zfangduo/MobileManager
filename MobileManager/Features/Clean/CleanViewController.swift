//
//  CleanViewController.swift
//  MobileManager
//
//  相册清理：初始态（画板 08）→ 扫描中（画板 09）→ 扫描结果（画板 03）→ 完成态（画板 07）。
//  选择页（画板 04）以全屏覆盖层打开，不显示 Tab。
//

import UIKit
import SnapKit

final class CleanViewController: AdaptivePageViewController {

    private enum Phase {
        case idle
        case scanning
        case result
        case success(freedMB: Double)
    }

    private var phase: Phase = .idle
    private var scanTimer: Timer?
    private var scanProgress: Double = 0

    // 扫描中
    private let scanPercentLabel = UILabel(font: PG.Font.heavy(20), alignment: .center)
    private let scanBar = ProgressBarView(colors: PG.Gradient.mint, height: 8)
    private let scanStatusLabel = UILabel(font: PG.Font.regular(13), color: PG.Color.t2, alignment: .center)
    private var scanRows: [CleanCategory: CategoryRow] = [:]

    // 结果 / 额度
    private var resultRows: [CleanCategory: CategoryRow] = [:]
    private let reviewButton = PrimaryButton(title: "查看相似照片", fontSize: 14, height: 50, radius: 16)
    private let quotaChip = ChipView("")
    private let resultTotalLabel = UILabel(font: PG.Font.heavy(32), alignment: .center)
    private let resultCountLabel = UILabel(font: PG.Font.caption, color: PG.Color.t3, alignment: .center)

    override func viewDidLoad() {
        super.viewDidLoad()
        reviewButton.addAction(UIAction { [weak self] _ in self?.openNextCategory() }, for: .touchUpInside)
        NotificationCenter.default.addObserver(self, selector: #selector(stateChanged), name: AppState.didChange, object: nil)
        render()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if case .idle = phase { render() }
    }

    @objc private func stateChanged() {
        updateQuotaChip()
        switch phase {
        case .scanning:
            return
        case .idle:
            render()
        case .result, .success:
            // 重置演示后回到初始态
            if AppState.shared.lastScanDate == nil {
                phase = .idle
                render()
            } else if case .result = phase {
                refreshResult()
            }
        }
    }

    #if DEBUG
    func debugShowResult() {
        AppState.shared.markScanned()
        phase = .result
        render()
    }

    func debugShowSuccess() {
        AppState.shared.markScanned()
        let freed = AppState.shared.completeCleanup(category: .similar, count: 12)
        phase = .success(freedMB: freed)
        render()
    }
    #endif

    private func render() {
        updateQuotaChip()
        switch phase {
        case .idle: renderIdle()
        case .scanning: renderScanning()
        case .result: renderResult()
        case .success(let freedMB): renderSuccess(freedMB: freedMB)
        }
        scrollToTop()
    }

    private func updateQuotaChip() {
        quotaChip.text = AppState.shared.quotaText
        quotaChip.style = AppState.shared.isPremium ? .gold : .mint
    }

    // MARK: - 初始态

    private func renderIdle() {
        let side = SideIconButton(emoji: "🧹", accessibilityLabel: "清理")
        side.isUserInteractionEnabled = false
        let header = PageHeaderView(title: "清理", subtitle: "相册智能清理 · 本地分析不上传", accessory: side)

        let state = AppState.shared
        let title: String
        let detail: String
        if state.reclaimableMB > 0 {
            title = "可释放 \(Format.size(mb: state.reclaimableMB))"
            let scanned = state.lastScanDate.map { "上次扫描 \(Format.relative($0))" } ?? "尚未扫描"
            detail = "\(scanned) · \(state.reclaimableCount) 项可清理"
        } else {
            title = "相册已清理干净"
            detail = "建议每周扫描一次，保持存储健康"
        }
        let hero = heroView(icon: "🪄", title: title, detail: detail, top: 30)

        let scanButton = PrimaryButton(title: "开始智能扫描")
        scanButton.addAction(UIAction { [weak self] _ in self?.startScan() }, for: .touchUpInside)

        let safety = CardView()
        let safetyText = UILabel(font: PG.Font.caption, color: PG.Color.t2, lines: 0)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 9
        safetyText.attributedText = NSAttributedString(
            string: "✓ 所有照片分析均在设备本地完成，不上传任何数据\n✓ 删除项进入「最近删除」，30 天内可恢复\n✓ 重要的「留」标记照片永不被自动选中",
            attributes: [.paragraphStyle: paragraph]
        )
        safety.add(safetyText)

        setContent(
            header: header,
            primary: [hero],
            secondary: [scanButton, CenteredContainer(quotaChip, top: 1), SectionTitleView("为什么安全", topPadding: 7), safety]
        )
    }

    // MARK: - 扫描中

    private func startScan() {
        scanProgress = 0
        phase = .scanning
        render()
        Haptics.light()
        let timer = Timer(timeInterval: 0.32, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.advanceScan() }
        }
        RunLoop.main.add(timer, forMode: .common)
        scanTimer = timer
    }

    private func advanceScan() {
        scanProgress = min(100, scanProgress + Double.random(in: 4...14))
        updateScanUI()
        guard scanProgress >= 100 else { return }
        scanTimer?.invalidate()
        scanTimer = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self, case .scanning = phase else { return }
            AppState.shared.markScanned()
            phase = .result
            Haptics.success()
            render()
        }
    }

    private func renderScanning() {
        let header = PageHeaderView(title: "扫描中", subtitle: "首次扫描约需 10–30 秒")

        let hero = heroView(icon: "🔍", title: nil, detail: nil, top: 24)
        let progress = UIStackView(axis: .vertical, spacing: 0, views: [scanPercentLabel, scanBar, scanStatusLabel])
        progress.setCustomSpacing(18, after: scanPercentLabel)
        progress.setCustomSpacing(10, after: scanBar)

        let list = ListCardView()
        scanRows = Dictionary(uniqueKeysWithValues: CleanCategory.allCases.map { ($0, CategoryRow(category: $0)) })
        list.setRows(CleanCategory.allCases.compactMap { scanRows[$0] })

        let privacy = CardView(padding: UIEdgeInsets(top: 14, left: 18, bottom: 14, right: 18))
        privacy.add(UILabel("🔒 分析全程在本机完成，不会上传照片", font: PG.Font.caption, color: PG.Color.t2, lines: 0))

        setContent(header: header, primary: [hero, progress], secondary: [list, privacy])
        updateScanUI()
    }

    private func updateScanUI() {
        scanPercentLabel.text = "\(Int(scanProgress))%"
        scanPercentLabel.accessibilityLabel = "扫描进度 \(Int(scanProgress))%"
        UIView.animate(withDuration: 0.12) { self.scanBar.progress = self.scanProgress / 100 }

        let active = CleanCategory.allCases.first { $0.scanRange.contains(scanProgress) && scanProgress < $0.scanRange.upperBound }
        scanStatusLabel.text = active?.scanningText ?? (scanProgress >= 100 ? "正在汇总结果…" : "正在扫描相册…")
        for category in CleanCategory.allCases {
            let status: CategoryRow.Status
            if scanProgress >= category.scanRange.upperBound {
                status = .scanDone
            } else if scanProgress >= category.scanRange.lowerBound {
                status = .scanning
            } else {
                status = .waiting
            }
            scanRows[category]?.apply(status)
        }
    }

    // MARK: - 结果

    private func renderResult() {
        let state = AppState.shared
        let when = state.lastScanDate.map { Format.relative($0) } ?? "刚刚"
        let header = PageHeaderView(title: "清理", subtitle: "扫描完成 · \(when)", accessory: ChipView("✓ 分析完成"))

        let totalCard = CardView()
        totalCard.applyTintedBackground(PG.Color.cyan.withAlphaComponent(0.09))
        totalCard.add(resultTotalLabel, resultCountLabel)
        totalCard.contentStack.spacing = 3

        let list = ListCardView()
        resultRows = [:]
        for category in CleanCategory.allCases {
            let row = CategoryRow(category: category)
            row.addAction(UIAction { [weak self] _ in self?.openSelect(category) }, for: .touchUpInside)
            resultRows[category] = row
        }
        list.setRows(CleanCategory.allCases.compactMap { resultRows[$0] })

        setContent(header: header, primary: [totalCard], secondary: [list, reviewButton, CenteredContainer(quotaChip, top: 1)])
        refreshResult()
    }

    /// 已清理的分类显示「已清理 · ✓ 完成」，可释放总量同步扣除
    private func refreshResult() {
        let state = AppState.shared
        let size = Format.compactSize(mb: state.reclaimableMB)
        let total = NSMutableAttributedString(string: "\(size.value) ", attributes: [.font: PG.Font.heavy(32), .foregroundColor: PG.Color.t1])
        total.append(NSAttributedString(string: "\(size.unit) 可释放", attributes: [.font: PG.Font.semibold(14), .foregroundColor: PG.Color.t1]))
        resultTotalLabel.attributedText = total
        resultCountLabel.text = "共 \(state.reclaimableCount) 项 · 本地分析 · 30 天可恢复"

        for (category, row) in resultRows {
            row.apply(state.isCleared(category) ? .cleared : .reclaimable)
        }

        if let next = state.pendingCategories.first {
            reviewButton.title = "查看\(next.name)"
            reviewButton.isEnabled = true
        } else {
            reviewButton.title = "全部分类已清理"
            reviewButton.isEnabled = false
        }
    }

    private func openNextCategory() {
        guard let next = AppState.shared.pendingCategories.first else { return }
        openSelect(next)
    }

    private func openSelect(_ category: CleanCategory) {
        let select = CleanSelectViewController(category: category)
        select.onCleaned = { [weak self] freedMB in
            guard let self else { return }
            phase = .success(freedMB: freedMB)
            render()
        }
        select.modalPresentationStyle = .fullScreen
        present(select, animated: true)
    }

    // MARK: - 完成态

    private func renderSuccess(freedMB: Double) {
        let check = UILabel("✓", font: PG.Font.bold(46), color: PG.Color.green, alignment: .center)
        let circle = UIView()
        circle.backgroundColor = PG.Color.green.withAlphaComponent(0.12)
        circle.layer.cornerRadius = 50
        circle.layer.borderWidth = 1
        circle.layer.borderColor = PG.Color.green.withAlphaComponent(0.4).cgColor
        circle.layer.shadowColor = PG.Color.green.cgColor
        circle.layer.shadowOpacity = 0.25
        circle.layer.shadowRadius = 20
        circle.addSubview(check)
        check.snp.makeConstraints { $0.center.equalToSuperview() }
        circle.snp.makeConstraints { $0.size.equalTo(100) }

        let title = UILabel("已释放 \(Format.size(mb: freedMB))", font: PG.Font.heavy(25), alignment: .center)
        let detail = UILabel("已移入「最近删除」，30 天内可恢复", font: PG.Font.regular(12.5), color: PG.Color.t2, alignment: .center)
        let hero = UIStackView(axis: .vertical, spacing: 0, alignment: .center, views: [circle, title, detail])
        hero.setCustomSpacing(20, after: circle)
        hero.setCustomSpacing(8, after: title)
        let heroContainer = UIView()
        heroContainer.addSubview(hero)
        hero.snp.makeConstraints {
            $0.top.equalToSuperview().inset(mode == .compact ? 70 : 30)
            $0.bottom.equalToSuperview().inset(12)
            $0.leading.trailing.equalToSuperview()
        }

        let tips = CardView()
        let tipsLabel = UILabel(font: PG.Font.caption, color: PG.Color.t3, lines: 0)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 10
        tipsLabel.attributedText = NSAttributedString(
            string: "📊 健康评分预计提升 3 分\n🔋 建议每周扫描一次，保持存储健康",
            attributes: [.paragraphStyle: paragraph]
        )
        tips.add(tipsLabel)

        let done = PrimaryButton(title: "完成", fontSize: 14, height: 50)
        done.addAction(UIAction { [weak self] _ in
            self?.phase = .idle
            self?.render()
        }, for: .touchUpInside)

        var actions: [UIView] = [done]
        if !AppState.shared.pendingCategories.isEmpty {
            let more = GhostButton(title: "继续清理其他分类", fontSize: 15, height: 50, radius: 16)
            more.addAction(UIAction { [weak self] _ in
                self?.phase = .result
                self?.render()
            }, for: .touchUpInside)
            actions.append(more)
        }

        setContent(header: nil, primary: [heroContainer, tips], secondary: actions)
    }

    // MARK: - 公共

    private func heroView(icon: String, title: String?, detail: String?, top: CGFloat) -> UIView {
        let badge = UIView()
        badge.layer.cornerRadius = 34
        badge.layer.cornerCurve = .continuous
        badge.layer.borderWidth = 1
        badge.layer.borderColor = PG.Color.mint.withAlphaComponent(0.3).cgColor
        badge.clipsToBounds = true
        let glow = GradientView(
            colors: [PG.Color.mint.withAlphaComponent(0.25), PG.Color.cyan.withAlphaComponent(0.08)],
            start: CGPoint(x: 0.3, y: 0.25), end: CGPoint(x: 1, y: 1)
        )
        glow.gradientLayer.type = .radial
        badge.addSubview(glow)
        glow.snp.makeConstraints { $0.edges.equalToSuperview() }
        let emoji = UILabel(icon, font: .systemFont(ofSize: 52), alignment: .center)
        badge.addSubview(emoji)
        emoji.snp.makeConstraints { $0.center.equalToSuperview() }
        badge.snp.makeConstraints { $0.size.equalTo(110) }

        var views: [UIView] = [badge]
        if let title { views.append(UILabel(title, font: PG.Font.heavy(20), alignment: .center)) }
        if let detail { views.append(UILabel(detail, font: PG.Font.regular(13), color: PG.Color.t2, lines: 2, alignment: .center)) }
        let stack = UIStackView(axis: .vertical, spacing: 6, alignment: .center, views: views)
        stack.setCustomSpacing(18, after: badge)

        let container = UIView()
        container.addSubview(stack)
        stack.snp.makeConstraints {
            $0.top.equalToSuperview().inset(top)
            $0.bottom.equalToSuperview().inset(title == nil ? 8 : 13)
            $0.leading.trailing.equalToSuperview()
        }
        return container
    }
}
