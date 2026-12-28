//
//  AppState.swift
//  MobileManager
//
//  全局业务状态：会员方案、每日免费清理额度、已清理分类、充电提醒开关。
//

import Foundation

final class AppState {

    static let shared = AppState()
    static let didChange = Notification.Name("PGAppStateDidChange")
    static let freeDailyLimit = 20

    private enum Key {
        static let plan = "pg.plan"
        static let planStart = "pg.planStart"
        static let quotaRemaining = "pg.quotaRemaining"
        static let quotaDay = "pg.quotaDay"
        static let reminderFull = "pg.reminderFull"
        static let reminderLow = "pg.reminderLow"
    }

    private let defaults: UserDefaults

    private(set) var plan: SubscriptionPlan?
    private(set) var planStart: Date?
    private(set) var quotaRemaining: Int
    private(set) var clearedCategories: Set<CleanCategory> = []
    private(set) var lastScanDate: Date?

    var isPremium: Bool { plan != nil }

    var reminderFull: Bool {
        didSet { defaults.set(reminderFull, forKey: Key.reminderFull) }
    }

    var reminderLow: Bool {
        didSet { defaults.set(reminderLow, forKey: Key.reminderLow) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        plan = defaults.string(forKey: Key.plan).flatMap(SubscriptionPlan.init(rawValue:))
        planStart = defaults.object(forKey: Key.planStart) as? Date
        quotaRemaining = defaults.object(forKey: Key.quotaRemaining) as? Int ?? Self.freeDailyLimit
        reminderFull = defaults.object(forKey: Key.reminderFull) as? Bool ?? true
        reminderLow = defaults.object(forKey: Key.reminderLow) as? Bool ?? true
        refreshDailyQuota(notify: false)
    }

    // MARK: - 免费额度

    /// 免费额度按自然日重置
    func refreshDailyQuota(notify: Bool = true) {
        let today = Format.day(Date())
        guard defaults.string(forKey: Key.quotaDay) != today else { return }
        defaults.set(today, forKey: Key.quotaDay)
        quotaRemaining = Self.freeDailyLimit
        defaults.set(quotaRemaining, forKey: Key.quotaRemaining)
        if notify { postChange() }
    }

    func canDelete(count: Int) -> Bool {
        isPremium || count <= quotaRemaining
    }

    var quotaText: String {
        isPremium ? "👑 Premium：清理无限制" : "🎁 免费额度：今日剩余 \(quotaRemaining)/\(Self.freeDailyLimit) 项"
    }

    var shortQuotaText: String {
        isPremium ? "👑 Premium · 清理无限制" : "免费额度剩余 \(quotaRemaining)/\(Self.freeDailyLimit)"
    }

    // MARK: - 清理

    func markScanned() {
        lastScanDate = Date()
        postChange()
    }

    /// 返回本次释放的容量（MB）
    @discardableResult
    func completeCleanup(category: CleanCategory, count: Int) -> Double {
        if !isPremium {
            quotaRemaining = max(0, quotaRemaining - count)
            defaults.set(quotaRemaining, forKey: Key.quotaRemaining)
        }
        clearedCategories.insert(category)
        postChange()
        return Double(count) * category.perItemMB
    }

    func isCleared(_ category: CleanCategory) -> Bool {
        clearedCategories.contains(category)
    }

    var pendingCategories: [CleanCategory] {
        CleanCategory.allCases.filter { !isCleared($0) }
    }

    var reclaimableMB: Double {
        pendingCategories.reduce(0) { $0 + $1.totalMB }
    }

    var reclaimableCount: Int {
        pendingCategories.reduce(0) { $0 + $1.totalCount }
    }

    // MARK: - 会员

    func activate(plan: SubscriptionPlan) {
        self.plan = plan
        planStart = Date()
        defaults.set(plan.rawValue, forKey: Key.plan)
        defaults.set(planStart, forKey: Key.planStart)
        postChange()
    }

    /// 恢复为免费用户的初始状态（对应原型「重置演示」）
    func resetDemo() {
        plan = nil
        planStart = nil
        quotaRemaining = Self.freeDailyLimit
        clearedCategories = []
        lastScanDate = nil
        reminderFull = true
        reminderLow = true
        defaults.removeObject(forKey: Key.plan)
        defaults.removeObject(forKey: Key.planStart)
        defaults.set(quotaRemaining, forKey: Key.quotaRemaining)
        defaults.set(Format.day(Date()), forKey: Key.quotaDay)
        postChange()
    }

    private func postChange() {
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}
