//
//  SystemMetricsService.swift
//  MobileManager
//
//  读取可通过公开接口获得的实时指标：CPU、内存、磁盘、热状态、电量与设备信息。
//

import UIKit
import Darwin

struct MemoryUsage {
    let usedBytes: UInt64
    let totalBytes: UInt64
    var fraction: Double { totalBytes == 0 ? 0 : min(1, Double(usedBytes) / Double(totalBytes)) }
}

struct DiskUsage {
    let usedBytes: UInt64
    let totalBytes: UInt64
    var fraction: Double { totalBytes == 0 ? 0 : min(1, Double(usedBytes) / Double(totalBytes)) }
}

struct BatterySnapshot {
    let level: Float
    let state: UIDevice.BatteryState
    /// 模拟器等无法读取电量时为 false，此时 level 为示例值
    let isLive: Bool
}

enum ThermalLevel {
    case normal, fair, serious, critical

    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal: self = .normal
        case .fair: self = .fair
        case .serious: self = .serious
        case .critical: self = .critical
        @unknown default: self = .normal
        }
    }

    var title: String {
        switch self {
        case .normal: return "❄️ 热状态正常"
        case .fair: return "🌡️ 轻微发热"
        case .serious: return "🔥 温度偏高"
        case .critical: return "🔥 严重过热"
        }
    }
}

final class SystemMetricsService {

    static let shared = SystemMetricsService()

    private var previousTicks: host_cpu_load_info?

    private init() {}

    // MARK: CPU

    /// 两次采样之间的整机 CPU 使用率（0–100）。首次调用只建立基准，返回 nil。
    func sampleCPUUsage() -> Double? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        defer { previousTicks = info }
        guard let previous = previousTicks else { return nil }

        let user = Double(info.cpu_ticks.0 &- previous.cpu_ticks.0)
        let system = Double(info.cpu_ticks.1 &- previous.cpu_ticks.1)
        let idle = Double(info.cpu_ticks.2 &- previous.cpu_ticks.2)
        let nice = Double(info.cpu_ticks.3 &- previous.cpu_ticks.3)
        let total = user + system + idle + nice
        guard total > 0 else { return nil }
        return (user + system + nice) / total * 100
    }

    // MARK: 内存

    func memoryUsage() -> MemoryUsage {
        let total = ProcessInfo.processInfo.physicalMemory
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return MemoryUsage(usedBytes: 0, totalBytes: total) }
        let pageSize = UInt64(vm_kernel_page_size)
        let usedPages = UInt64(stats.active_count) + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)
        return MemoryUsage(usedBytes: min(total, usedPages * pageSize), totalBytes: total)
    }

    // MARK: 磁盘

    func diskUsage() -> DiskUsage {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let values = try? url.resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity,
              let available = values.volumeAvailableCapacityForImportantUsage else {
            return DiskUsage(usedBytes: 0, totalBytes: 0)
        }
        let totalBytes = UInt64(max(0, total))
        let availableBytes = UInt64(max(0, available))
        return DiskUsage(usedBytes: totalBytes > availableBytes ? totalBytes - availableBytes : 0, totalBytes: totalBytes)
    }

    // MARK: 热状态 / 电池

    var thermalLevel: ThermalLevel {
        ThermalLevel(ProcessInfo.processInfo.thermalState)
    }

    func battery() -> BatterySnapshot {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let level = device.batteryLevel
        guard level >= 0, device.batteryState != .unknown else {
            return BatterySnapshot(level: DemoData.fallbackBatteryLevel, state: .unplugged, isLive: false)
        }
        return BatterySnapshot(level: level, state: device.batteryState, isLive: true)
    }

    // MARK: 设备信息

    var modelIdentifier: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var systemInfo = utsname()
        uname(&systemInfo)
        return withUnsafeBytes(of: &systemInfo.machine) { buffer in
            String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    var systemVersion: String {
        "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
    }

    var processorCount: Int {
        ProcessInfo.processInfo.processorCount
    }

    var physicalMemoryText: String {
        let gigabytes = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824
        return "\(Int(gigabytes.rounded())) GB"
    }
}
