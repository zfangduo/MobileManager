//
//  SubscriptionPlan.swift
//  MobileManager
//

import Foundation

enum SubscriptionPlan: String, CaseIterable {
    case yearly
    case monthly
    case lifetime

    static let trialDays = 3

    var title: String {
        switch self {
        case .yearly: return "连续包年"
        case .monthly: return "连续包月"
        case .lifetime: return "终身买断"
        }
    }

    var detail: String {
        switch self {
        case .yearly: return "\(Self.trialDays) 天免费试用，随后 ¥45/年"
        case .monthly: return "随时取消"
        case .lifetime: return "一次付费，永久使用"
        }
    }

    var price: String {
        switch self {
        case .yearly: return "¥45"
        case .monthly: return "¥12"
        case .lifetime: return "¥88"
        }
    }

    var priceNote: String {
        switch self {
        case .yearly: return "约 ¥3.75/月"
        case .monthly: return "每月"
        case .lifetime: return "一次性"
        }
    }

    var badge: String? {
        self == .yearly ? "省 69% · 推荐" : nil
    }

    var callToAction: String {
        switch self {
        case .yearly: return "开始 \(Self.trialDays) 天免费试用"
        case .monthly: return "订阅包月 ¥12"
        case .lifetime: return "一次买断 ¥88"
        }
    }

    /// 条款文案按方案区分：买断不存在自动续订
    var terms: String {
        switch self {
        case .yearly:
            return "试用结束后经 Apple 账户自动续订，可随时在「设置 › Apple ID › 订阅」中取消，取消前 24 小时不扣费。"
        case .monthly:
            return "每月经 Apple 账户自动续订，可随时在「设置 › Apple ID › 订阅」中取消，取消前 24 小时不扣费。"
        case .lifetime:
            return "一次性购买，不会自动续订。"
        }
    }

    /// 「我的」页会员横幅中的方案名
    var memberName: String {
        switch self {
        case .yearly: return "年度订阅"
        case .monthly: return "月度订阅"
        case .lifetime: return "终身买断"
        }
    }

    func memberDetail(since start: Date) -> String {
        let calendar = Calendar.current
        switch self {
        case .yearly:
            let trialEnd = calendar.date(byAdding: .day, value: Self.trialDays, to: start) ?? start
            return "试用至 \(Format.day(trialEnd)) · 之后 ¥45/年 · 可随时取消"
        case .monthly:
            let next = calendar.date(byAdding: .month, value: 1, to: start) ?? start
            return "下次扣费 \(Format.day(next)) · ¥12/月 · 可随时取消"
        case .lifetime:
            return "一次付费，永久有效"
        }
    }

    var activationMessage: String {
        self == .yearly ? "🎉 Premium 已激活 · \(Self.trialDays) 天免费试用" : "🎉 Premium 已激活 · \(memberName)"
    }
}
