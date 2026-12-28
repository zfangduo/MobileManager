//
//  AppRouter.swift
//  MobileManager
//

import UIKit

enum AppTab: Int, CaseIterable {
    case home, battery, clean, monitor, me

    var title: String {
        switch self {
        case .home: return "健康"
        case .battery: return "电池"
        case .clean: return "清理"
        case .monitor: return "监控"
        case .me: return "我的"
        }
    }

    var icon: String {
        switch self {
        case .home: return "🛡️"
        case .battery: return "🔋"
        case .clean: return "🧹"
        case .monitor: return "⚡"
        case .me: return "👤"
        }
    }
}

/// 付费墙触发原因，决定条款上方的金色提示文案
enum PaywallReason {
    case upgrade
    case feature(String)
    case cleanupQuota(selected: Int, remaining: Int)

    var message: String? {
        switch self {
        case .upgrade:
            return nil
        case .feature(let name):
            return "\(name) — 此功能需 Premium 解锁。"
        case .cleanupQuota(_, let remaining) where remaining == 0:
            return "今日免费额度（\(AppState.freeDailyLimit) 项）已用完 — 升级 Premium 即可无限制清理。"
        case .cleanupQuota(let selected, let remaining):
            return "本次清理 \(selected) 项，超出今日剩余免费额度 \(remaining) 项 — 升级 Premium 即可无限制清理。"
        }
    }
}

protocol AppRouting: AnyObject {
    func select(_ tab: AppTab)
    /// `onUnlock` 在订阅或恢复购买成功后调用，用于继续被拦截的操作
    func presentPaywall(_ reason: PaywallReason, from presenter: UIViewController?, onUnlock: (() -> Void)?)
}

enum AppRouter {
    static weak var shared: AppRouting?

    /// Premium 功能入口：已解锁直接提示，否则弹出付费墙
    static func requirePremium(feature: String, from presenter: UIViewController? = nil) {
        if AppState.shared.isPremium {
            Toast.show("Premium 已解锁：\(feature)")
        } else {
            shared?.presentPaywall(.feature(feature), from: presenter, onUnlock: nil)
        }
    }
}
