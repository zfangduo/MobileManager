//
//  PurchaseService.swift
//  MobileManager
//

import Foundation

protocol PurchaseServicing {
    func purchase(_ plan: SubscriptionPlan) async throws
    /// 返回恢复到的方案；没有可恢复的购买时返回 nil
    func restore(preferred plan: SubscriptionPlan) async throws -> SubscriptionPlan?
}

/// 模拟购买流程，与原型一致：点击即解锁。
/// 接入 App Store Connect 商品后替换为基于 StoreKit 2 的实现即可，界面层只依赖 PurchaseServicing。
struct SimulatedPurchaseService: PurchaseServicing {

    var latency: Duration = .milliseconds(700)

    func purchase(_ plan: SubscriptionPlan) async throws {
        try await Task.sleep(for: latency)
    }

    func restore(preferred plan: SubscriptionPlan) async throws -> SubscriptionPlan? {
        try await Task.sleep(for: latency)
        return plan
    }
}
