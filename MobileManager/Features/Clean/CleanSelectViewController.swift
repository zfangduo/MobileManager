//
//  CleanSelectViewController.swift
//  MobileManager
//
//  相册清理 · 智能选择（画板 04 / DUO 07 / DUO 08）。
//  - compact：3 列网格 + 贴底工具栏（全选可删 · 删除已选）
//  - expanded：4 列网格 + 右侧选择摘要与删除按钮
//  - book：左半屏 3 列网格，右半屏选择摘要
//  - tent：上半屏 6 列网格，下半屏选择摘要
//

import UIKit
import SnapKit

final class CleanSelectViewController: UIViewController {

    /// 删除成功后回调释放的容量（MB），此时选择页已关闭
    var onCleaned: ((Double) -> Void)?

    private let category: CleanCategory
    private var selection = Set<Int>()
    private var itemCount: Int { category.groupCount }

    private let navBar = UIView()
    private let titleLabel = UILabel(font: PG.Font.bold(16), alignment: .center)
    private let subtitleLabel = UILabel(font: PG.Font.caption, color: PG.Color.t3, alignment: .center)
    private let quotaChip = ChipView("")
    private let tipLabel = UILabel("✦ 星标为建议保留的最佳画质", font: PG.Font.caption, color: PG.Color.t3)
    private lazy var quotaRow = UIStackView(axis: .horizontal, spacing: 8, alignment: .center, views: [quotaChip, tipLabel])

    private let layout = UICollectionViewFlowLayout()
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)

    private let summaryCard = CardView()
    private let summaryCountLabel = UILabel()
    private let summarySizeLabel = UILabel(font: PG.Font.regular(12.5), color: PG.Color.t2)
    private let sideScroll = UIScrollView()
    private let sideStack = UIStackView(axis: .vertical, spacing: 12)

    private let bottomBar = UIView()
    private let allButton = GhostButton(title: "全选", fontSize: 13.5, height: 48)
    private let deleteButton = PrimaryButton(title: "删除已选（0）", fontSize: 14, height: 48, radius: 14)
    private let actions = UIStackView(axis: .horizontal, spacing: 10)

    private var appliedMode: LayoutMode?
    private var columns = 3
    private var spacing: CGFloat = 4

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(category: CleanCategory) {
        self.category = category
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = PG.Color.screen
        setupNavBar()
        setupCollection()
        setupSidePanel()
        setupBottomBar()

        tipLabel.isHidden = category != .similar
        quotaChip.setContentHuggingPriority(.required, for: .horizontal)
        quotaChip.setContentCompressionResistancePriority(.required, for: .horizontal)
        quotaRow.addArrangedSubview(UIView())
        tipLabel.adjustsFontSizeToFitWidth = true
        tipLabel.minimumScaleFactor = 0.85

        let edgePan = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(edgeSwiped(_:)))
        edgePan.edges = .left
        view.addGestureRecognizer(edgePan)

        NotificationCenter.default.addObserver(self, selector: #selector(layoutModeChanged), name: LayoutEnvironment.didChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(updateSelectionUI), name: AppState.didChange, object: nil)
        updateSelectionUI()
    }

    // MARK: - 视图搭建

    private func setupNavBar() {
        let back = ExpandedHitButton(type: .system)
        back.setTitle("‹", for: .normal)
        back.titleLabel?.font = PG.Font.regular(30)
        back.tintColor = PG.Color.t1
        back.contentHorizontalAlignment = .leading
        back.accessibilityLabel = "返回"
        back.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true) }, for: .touchUpInside)

        let smart = ExpandedHitButton(type: .system)
        smart.setTitle("智能推荐", for: .normal)
        smart.titleLabel?.font = PG.Font.bold(12.5)
        smart.tintColor = PG.Color.mint
        smart.contentHorizontalAlignment = .trailing
        smart.addAction(UIAction { [weak self] _ in self?.smartSelect() }, for: .touchUpInside)

        titleLabel.text = category.name
        titleLabel.accessibilityTraits = .header
        let titles = UIStackView(axis: .vertical, spacing: 2, alignment: .center, views: [titleLabel, subtitleLabel])

        navBar.addSubview(back)
        navBar.addSubview(smart)
        navBar.addSubview(titles)
        back.snp.makeConstraints {
            $0.leading.top.bottom.equalToSuperview()
            $0.width.equalTo(64)
            $0.height.equalTo(PG.Metric.tap)
        }
        smart.snp.makeConstraints {
            $0.trailing.centerY.equalToSuperview()
            $0.width.equalTo(64)
            $0.height.equalTo(PG.Metric.tap)
        }
        titles.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.leading.greaterThanOrEqualTo(back.snp.trailing)
            $0.trailing.lessThanOrEqualTo(smart.snp.leading)
        }
        view.addSubview(navBar)
    }

    private func setupCollection() {
        layout.minimumInteritemSpacing = spacing
        layout.minimumLineSpacing = spacing
        collectionView.backgroundColor = .clear
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceVertical = true
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.register(PhotoCell.self, forCellWithReuseIdentifier: PhotoCell.reuseIdentifier)
        collectionView.dataSource = self
        collectionView.delegate = self
        view.addSubview(collectionView)
    }

    private func setupSidePanel() {
        summaryCard.add(
            UILabel("已选", font: PG.Font.caption, color: PG.Color.t3),
            summaryCountLabel,
            summarySizeLabel
        )
        summaryCard.contentStack.spacing = 4
        sideScroll.showsVerticalScrollIndicator = false
        sideScroll.alwaysBounceVertical = false
        sideScroll.contentInsetAdjustmentBehavior = .never
        sideScroll.addSubview(sideStack)
        sideStack.snp.makeConstraints {
            $0.edges.equalTo(sideScroll.contentLayoutGuide)
            $0.width.equalTo(sideScroll.frameLayoutGuide)
        }
        view.addSubview(sideScroll)
    }

    private func setupBottomBar() {
        bottomBar.backgroundColor = PG.Color.screen.withAlphaComponent(0.94)
        let line = HairlineView()
        bottomBar.addSubview(line)
        line.snp.makeConstraints { $0.top.leading.trailing.equalToSuperview() }

        allButton.addAction(UIAction { [weak self] _ in self?.toggleSelectAll() }, for: .touchUpInside)
        deleteButton.addAction(UIAction { [weak self] _ in self?.deleteSelected() }, for: .touchUpInside)
        view.addSubview(bottomBar)
    }

    // MARK: - 布局

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyLayout()
        updateItemSize()
    }

    @objc private func layoutModeChanged() {
        appliedMode = nil
        view.setNeedsLayout()
    }

    private func applyLayout() {
        let mode = LayoutEnvironment.shared.mode
        guard appliedMode != mode else { return }
        appliedMode = mode

        quotaRow.removeFromSuperview()
        actions.removeAllArranged()
        sideStack.removeAllArranged()
        summaryCard.removeFromSuperview()

        let safe = view.safeAreaLayoutGuide
        let margin: CGFloat
        switch mode {
        case .compact: margin = 20; columns = 3; spacing = 4
        case .expanded: margin = 32; columns = 4; spacing = 6
        case .book: margin = 26; columns = 3; spacing = 6
        case .tent: margin = 32; columns = 6; spacing = 6
        }
        layout.minimumInteritemSpacing = spacing
        layout.minimumLineSpacing = spacing

        let isCompact = mode == .compact
        bottomBar.isHidden = !isCompact
        sideScroll.isHidden = isCompact

        navBar.snp.remakeConstraints {
            $0.top.equalTo(safe).offset(6)
            $0.leading.equalTo(safe).offset(margin)
            if mode == .book {
                $0.trailing.equalTo(view.snp.centerX).offset(-PG.Metric.hingeGap / 2)
            } else {
                $0.trailing.equalTo(safe).offset(-margin)
            }
        }

        if isCompact {
            actions.axis = .horizontal
            actions.addArrangedSubview(allButton)
            actions.addArrangedSubview(deleteButton)
            allButton.setContentHuggingPriority(.required, for: .horizontal)
            bottomBar.addSubview(actions)
            actions.snp.remakeConstraints {
                $0.top.equalToSuperview().inset(14)
                $0.leading.equalTo(safe).offset(margin)
                $0.trailing.equalTo(safe).offset(-margin)
                $0.bottom.equalTo(safe).offset(-8)
            }
            bottomBar.snp.remakeConstraints { $0.leading.trailing.bottom.equalToSuperview() }

            view.addSubview(quotaRow)
            quotaRow.snp.remakeConstraints {
                $0.top.equalTo(navBar.snp.bottom).offset(6)
                $0.leading.equalTo(safe).offset(margin)
                $0.trailing.lessThanOrEqualTo(safe).offset(-margin)
            }
            collectionView.snp.remakeConstraints {
                $0.top.equalTo(quotaRow.snp.bottom).offset(10)
                $0.leading.equalTo(safe).offset(margin)
                $0.trailing.equalTo(safe).offset(-margin)
                $0.bottom.equalTo(bottomBar.snp.top)
            }
            collectionView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 16, right: 0)
        } else {
            actions.axis = .vertical
            actions.addArrangedSubview(deleteButton)
            actions.addArrangedSubview(allButton)
            sideStack.addArrangedSubview(summaryCard)
            sideStack.addArrangedSubview(quotaRow)
            sideStack.addArrangedSubview(actions)
            sideStack.setCustomSpacing(16, after: quotaRow)

            switch mode {
            case .expanded:
                collectionView.snp.remakeConstraints {
                    $0.top.equalTo(navBar.snp.bottom).offset(12)
                    $0.leading.equalTo(safe).offset(margin)
                    $0.bottom.equalToSuperview()
                    $0.width.equalTo(sideScroll).multipliedBy(1.35)
                }
                sideScroll.snp.remakeConstraints {
                    $0.top.equalTo(collectionView)
                    $0.leading.equalTo(collectionView.snp.trailing).offset(22)
                    $0.trailing.equalTo(safe).offset(-margin)
                    $0.bottom.equalTo(safe).offset(-12)
                }
            case .book:
                collectionView.snp.remakeConstraints {
                    $0.top.equalTo(navBar.snp.bottom).offset(12)
                    $0.leading.equalTo(safe).offset(margin)
                    $0.trailing.equalTo(view.snp.centerX).offset(-PG.Metric.hingeGap / 2)
                    $0.bottom.equalToSuperview()
                }
                sideScroll.snp.remakeConstraints {
                    $0.top.equalTo(navBar)
                    $0.leading.equalTo(view.snp.centerX).offset(PG.Metric.hingeGap / 2)
                    $0.trailing.equalTo(safe).offset(-margin)
                    $0.bottom.equalTo(safe).offset(-12)
                }
            default:
                collectionView.snp.remakeConstraints {
                    $0.top.equalTo(navBar.snp.bottom).offset(12)
                    $0.leading.equalTo(safe).offset(margin)
                    $0.trailing.equalTo(safe).offset(-margin)
                    $0.bottom.equalTo(view.snp.centerY).offset(-PG.Metric.hingeBand / 2)
                }
                sideScroll.snp.remakeConstraints {
                    $0.top.equalTo(view.snp.centerY).offset(PG.Metric.hingeBand / 2 + 16)
                    $0.leading.equalTo(safe).offset(margin)
                    $0.trailing.equalTo(safe).offset(-margin)
                    $0.bottom.equalTo(safe).offset(-12)
                }
            }
            collectionView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: mode == .tent ? 16 : view.safeAreaInsets.bottom + 20, right: 0)
        }
        collectionView.collectionViewLayout.invalidateLayout()
    }

    private func updateItemSize() {
        let width = collectionView.bounds.width
        guard width > 0 else { return }
        let side = floor((width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
        if layout.itemSize.width != side {
            layout.itemSize = CGSize(width: side, height: side)
            layout.invalidateLayout()
            collectionView.reloadData()
        }
    }

    // MARK: - 选择

    private var deletableIndices: [Int] {
        (0..<itemCount).filter { !category.isKeepSuggestion(at: $0) }
    }

    private var isAllDeletableSelected: Bool {
        let targets = deletableIndices
        return !targets.isEmpty && targets.allSatisfy(selection.contains)
    }

    private func toggle(_ index: Int) {
        if selection.contains(index) {
            selection.remove(index)
        } else {
            selection.insert(index)
        }
        Haptics.selection()
        collectionView.reloadItems(at: [IndexPath(item: index, section: 0)])
        updateSelectionUI()
    }

    /// 智能推荐：相似照片选中每组中非最佳的一张；其他分类按建议规则选中
    private func smartSelect() {
        selection = Set((0..<itemCount).filter { index in
            category == .similar ? !category.isKeepSuggestion(at: index) : index % 3 != 0
        })
        collectionView.reloadData()
        updateSelectionUI()
        Haptics.light()
        let reason = category == .similar ? "画质较差的" : "建议清理的"
        Toast.show("智能推荐：已选中\(reason) \(selection.count) 项")
    }

    /// 全选只选可删项，星标「建议保留」照片永不被自动选中；再次点击取消全选
    private func toggleSelectAll() {
        if isAllDeletableSelected {
            selection.removeAll()
        } else {
            selection = Set(deletableIndices)
            let skipped = itemCount - deletableIndices.count
            if skipped > 0 { Toast.show("已跳过 \(skipped) 张星标「建议保留」照片") }
        }
        Haptics.light()
        collectionView.reloadData()
        updateSelectionUI()
    }

    @objc private func updateSelectionUI() {
        let count = selection.count
        let freed = Format.size(mb: Double(count) * category.perItemMB)

        subtitleLabel.text = category == .similar
            ? "已选 \(count) 项 · 本组 \(itemCount) 项 / 共 \(category.totalCount) 项"
            : "已选 \(count) 项 · 共 \(itemCount) 项"

        deleteButton.isEnabled = count > 0
        deleteButton.title = count > 0 ? "删除已选（\(count)）· 释放 \(freed)" : "删除已选（0）"

        let allTitle = isAllDeletableSelected ? "取消全选" : (category == .similar ? "全选可删" : "全选")
        allButton.setTitle(allTitle)

        let countText = NSMutableAttributedString(string: "\(count) ", attributes: [.font: PG.Font.heavy(40), .foregroundColor: PG.Color.t1])
        countText.append(NSAttributedString(string: "项", attributes: [.font: PG.Font.semibold(15), .foregroundColor: PG.Color.t2]))
        summaryCountLabel.attributedText = countText
        summarySizeLabel.text = "预计释放 \(freed)"

        quotaChip.text = AppState.shared.shortQuotaText
        quotaChip.style = AppState.shared.isPremium ? .gold : .mint
    }

    // MARK: - 删除

    private func deleteSelected() {
        let count = selection.count
        guard count > 0 else {
            Toast.show("请先选择要清理的项目")
            return
        }
        let state = AppState.shared
        guard state.canDelete(count: count) else {
            Haptics.warning()
            AppRouter.shared?.presentPaywall(
                .cleanupQuota(selected: count, remaining: state.quotaRemaining),
                from: self,
                onUnlock: { [weak self] in self?.performDelete() }
            )
            return
        }
        performDelete()
    }

    private func performDelete() {
        let count = selection.count
        guard count > 0 else { return }
        let freed = AppState.shared.completeCleanup(category: category, count: count)
        Haptics.success()
        Toast.show("🧹 清理完成，已释放 \(Format.size(mb: freed))")
        let completion = onCleaned
        dismiss(animated: true) { completion?(freed) }
    }

    @objc private func edgeSwiped(_ gesture: UIScreenEdgePanGestureRecognizer) {
        if gesture.state == .recognized { dismiss(animated: true) }
    }
}

extension CleanSelectViewController: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        itemCount
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PhotoCell.reuseIdentifier, for: indexPath) as! PhotoCell
        cell.configure(category: category, index: indexPath.item, selected: selection.contains(indexPath.item), side: layout.itemSize.width)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        toggle(indexPath.item)
    }
}
