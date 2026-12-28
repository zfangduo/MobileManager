//
//  Formatters.swift
//  MobileManager
//

import Foundation

enum Format {

    /// 存储容量按十进制换算，与 iOS「设置 › 通用 › 存储空间」一致（1.6 GB = 1600 MB）。
    /// 数值与单位之间用不换行空格，避免「2.8 / GB」被拆成两行。
    static func size(mb: Double) -> String {
        let rounded = mb.rounded()
        if rounded >= 1000 {
            return String(format: "%.1f\u{00A0}GB", rounded / 1000)
        }
        return "\(Int(rounded))\u{00A0}MB"
    }

    /// 指标卡上的紧凑写法，如「2.8G」「420M」
    static func compactSize(mb: Double) -> (value: String, unit: String) {
        let rounded = mb.rounded()
        if rounded >= 1000 {
            return (String(format: "%.1f", rounded / 1000), "GB")
        }
        return ("\(Int(rounded))", "MB")
    }

    static func gigabytes(bytes: UInt64, fractionDigits: Int = 1) -> String {
        String(format: "%.\(fractionDigits)f", Double(bytes) / 1_000_000_000)
    }

    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded()))%"
    }

    private static let locale = Locale(identifier: "zh_CN")

    /// 「12月24日 星期四 · 下午好」
    static func homeDateLine(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "M月d日 EEEE"
        return "\(formatter.string(from: date)) · \(greeting(for: date))"
    }

    static func greeting(for date: Date) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        default: return "晚上好"
        }
    }

    static func relative(_ date: Date, now: Date = Date()) -> String {
        if now.timeIntervalSince(date) < 60 { return "刚刚" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: now)
    }

    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func duration(hours: Double) -> String {
        let totalMinutes = Int((hours * 60).rounded())
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        if h == 0 { return "\(m) 分" }
        return m == 0 ? "\(h) 小时" : "\(h) 小时 \(m) 分"
    }
}
