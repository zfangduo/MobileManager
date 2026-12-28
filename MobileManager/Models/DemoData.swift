//
//  DemoData.swift
//  MobileManager
//
//  iOS 未开放电池健康度、循环次数、电池温度与历史电量的公开接口，
//  这些指标使用设计稿中的示例值；可实时读取的指标见 SystemMetricsService。
//

import CoreGraphics

enum DemoData {
    static let healthScore = 86
    static let healthScoreDelta = 2
    static let batteryScore = 84
    static let storageScore = 61
    static let processorScore = 92

    static let batteryHealthPercent = 84
    static let batteryCycles = 312
    static let batteryTemperature = 33.6
    static let fallbackBatteryLevel: Float = 0.68
    /// 满电续航估算（小时），用于「预计可用」时长
    static let fullChargeHours = 10.8

    /// 24 小时电量曲线，坐标归一化到 0–1（y = 0 为顶部）
    static let batteryHistory: [CGPoint] = ([
        (0, 10), (30, 10), (55, 70), (80, 76), (120, 72), (150, 52),
        (180, 58), (215, 38), (250, 44), (285, 33), (330, 22),
    ] as [(CGFloat, CGFloat)]).map { CGPoint(x: $0.0 / 330, y: $0.1 / 84) }
}
