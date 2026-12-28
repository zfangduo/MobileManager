//
//  LayoutEnvironment.swift
//  MobileManager
//
//  设备形态 → 布局模式（设计稿 V1.1 · 03 iPhone Duo 适配）
//
//  - compact：普通 iPhone / Duo 外屏，单栏，内容收在安全区内
//  - expanded：Duo 内屏展开（regular 宽度）/ iPad，左右并排
//  - book：半折 · 竖直折痕，左＝观看区，右＝操作区（Tab、Sheet 只在右半屏）
//  - tent：半折 · 水平折痕，上＝观看区，下＝操作区（Sheet 不跨折痕）
//

import UIKit

enum LayoutMode: String, CaseIterable {
    case compact
    case expanded
    case book
    case tent

    var isWide: Bool { self != .compact }
    var isHalfFolded: Bool { self == .book || self == .tent }

    var displayName: String {
        switch self {
        case .compact: return "单栏（iPhone / Duo 外屏）"
        case .expanded: return "内屏展开 · 左右并排"
        case .book: return "半折 · 书本（竖直折痕）"
        case .tent: return "半折 · 帐篷（水平折痕）"
        }
    }
}

final class LayoutEnvironment {

    static let shared = LayoutEnvironment()
    static let didChange = Notification.Name("PGLayoutModeDidChange")

    private(set) var mode: LayoutMode = .compact
    private var containerSize: CGSize = .zero
    private var horizontalSizeClass: UIUserInterfaceSizeClass = .compact
    private var isHingePartiallyOpen = false

    /// 仅用于在非折叠设备上预览半折布局（「我的 › ⚙️」中切换，DEBUG 构建可见）
    var previewOverride: LayoutMode? {
        didSet { recompute() }
    }

    private init() {}

    func update(size: CGSize, traits: UITraitCollection) {
        containerSize = size
        horizontalSizeClass = traits.horizontalSizeClass
        recompute()
    }

    func updateHinge(partiallyOpen: Bool) {
        isHingePartiallyOpen = partiallyOpen
        recompute()
    }

    private func recompute() {
        let resolved = previewOverride ?? resolveMode()
        guard resolved != mode else { return }
        mode = resolved
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }

    private func resolveMode() -> LayoutMode {
        let isWideEnough = horizontalSizeClass == .regular || containerSize.width >= 560
        // 系统只提供折页角度与开合状态，不提供折痕方向：
        // 折痕总是平分屏幕较长的一边，横持时为竖直折痕（书本），竖持时为水平折痕（帐篷）。
        if isHingePartiallyOpen, containerSize.width >= 500 || containerSize.height >= 900 {
            return containerSize.width > containerSize.height ? .book : .tent
        }
        return isWideEnough ? .expanded : .compact
    }
}

/// 观察折页状态。UIHingeInteraction 自 iOS 27.1 起可用，低版本与非折叠设备上视为未半折。
enum HingeObserver {
    static func install(on view: UIView) {
        guard #available(iOS 27.1, *) else { return }
        let interaction = UIHingeInteraction { _, update in
            let partiallyOpen = update.hinge?.status == .partiallyOpen
            LayoutEnvironment.shared.updateHinge(partiallyOpen: partiallyOpen)
        }
        view.addInteraction(interaction)
    }
}
