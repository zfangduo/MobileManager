//
//  CleanCategory.swift
//  MobileManager
//

import UIKit

enum CleanCategory: String, CaseIterable {
    case similar
    case screenshot
    case blurry
    case video

    var name: String {
        switch self {
        case .similar: return "相似照片"
        case .screenshot: return "屏幕截图"
        case .blurry: return "模糊照片"
        case .video: return "大体积视频"
        }
    }

    var icon: String {
        switch self {
        case .similar: return "🖼️"
        case .screenshot: return "📋"
        case .blurry: return "🌫️"
        case .video: return "🎬"
        }
    }

    var tint: UIColor {
        switch self {
        case .similar: return PG.Color.mint
        case .screenshot: return PG.Color.cyan
        case .blurry: return PG.Color.purple
        case .video: return PG.Color.pink
        }
    }

    /// 本分类识别出的总项数
    var totalCount: Int {
        switch self {
        case .similar: return 68
        case .screenshot: return 24
        case .blurry: return 18
        case .video: return 22
        }
    }

    /// 选择页一次展示的项数（相似照片按组展示，每组 24 项）
    var groupCount: Int { min(24, totalCount) }

    var totalMB: Double {
        switch self {
        case .similar: return 1600
        case .screenshot: return 420
        case .blurry: return 310
        case .video: return 470
        }
    }

    /// 释放量按「分类容量 ÷ 分类总数」折算，选择页与完成页保持一致
    var perItemMB: Double { totalMB / Double(totalCount) }

    var summary: String {
        switch self {
        case .similar: return "\(totalCount) 项 · 保留每组最佳画质"
        case .screenshot: return "\(totalCount) 项 · 含 8 天前旧截图"
        case .blurry: return "\(totalCount) 项 · 对焦失败检测"
        case .video: return "\(totalCount) 项 · 超 100 MB"
        }
    }

    var scanDescription: String {
        switch self {
        case .similar: return "按拍摄时间与画面相似度分组"
        case .screenshot: return "识别截图与旧截图"
        case .blurry: return "对焦失败检测"
        case .video: return "超过 100 MB 的视频"
        }
    }

    var scanningText: String {
        switch self {
        case .similar: return "检测相似照片…"
        case .screenshot: return "整理屏幕截图…"
        case .blurry: return "识别模糊照片…"
        case .video: return "汇总大体积视频…"
        }
    }

    /// 扫描进度区间（百分比），与「扫描中」画板 62% 时的状态一致
    var scanRange: ClosedRange<Double> {
        switch self {
        case .similar: return 10...35
        case .screenshot: return 35...55
        case .blurry: return 55...78
        case .video: return 78...100
        }
    }

    /// 相似照片中每组的第一张为画质最佳的「建议保留」项，永不被自动选中
    func isKeepSuggestion(at index: Int) -> Bool {
        self == .similar && index % 2 == 0
    }
}
