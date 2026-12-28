//
//  Theme.swift
//  MobileManager
//
//  PhoneGuard 设计令牌（设计稿 V1.1 · 01 设计语言）
//

import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// 把半透明色叠加到不透明底色上，得到不透明结果。
    /// 渐变端点需用不透明色，否则 CAGradientLayer 在不透明与透明之间插值时会出现明显色带。
    func composited(over base: UIColor) -> UIColor {
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        base.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(
            red: r1 * a1 + r2 * (1 - a1),
            green: g1 * a1 + g2 * (1 - a1),
            blue: b1 * a1 + b2 * (1 - a1),
            alpha: 1
        )
    }
}

enum PG {

    enum Color {
        static let background = UIColor(hex: 0x07090F)
        static let screen = UIColor(hex: 0x0B0E15)
        static let surface = UIColor(hex: 0x121722)
        static let card = UIColor(hex: 0x161C2A)
        static let card2 = UIColor(hex: 0x1B2334)
        static let sheet = UIColor(hex: 0x10141E)
        static let line = UIColor(white: 1, alpha: 0.07)

        static let mint = UIColor(hex: 0x00E5A0)
        static let cyan = UIColor(hex: 0x38C8FF)
        static let green = UIColor(hex: 0x34D399)
        static let amber = UIColor(hex: 0xFFB020)
        static let red = UIColor(hex: 0xFF5C5C)
        static let purple = UIColor(hex: 0xA78BFA)
        static let pink = UIColor(hex: 0xF472B6)
        static let gold = UIColor(hex: 0xF5C04A)

        static let t1 = UIColor(hex: 0xF2F5FA)
        static let t2 = UIColor(hex: 0x8B96A9)
        /// V1.1 提亮（原 #525D70 在深色底上对比度不足 3:1）
        static let t3 = UIColor(hex: 0x7C879B)

        static let onMint = UIColor(hex: 0x04120C)
        static let onGold = UIColor(hex: 0x221604)
    }

    enum Gradient {
        static let mint = [UIColor(hex: 0x00E5A0), UIColor(hex: 0x38C8FF)]
        static let gold = [UIColor(hex: 0xF5C04A), UIColor(hex: 0xFF8A3D)]
        static let battery = [UIColor(hex: 0x0BD968), UIColor(hex: 0x00E5A0)]
        static let memory = [UIColor(hex: 0x38C8FF), UIColor(hex: 0xA78BFA)]
        static let disk = [UIColor(hex: 0xFFB020), UIColor(hex: 0xFF5C5C)]
    }

    enum Font {
        static func regular(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .regular) }
        static func medium(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .medium) }
        static func semibold(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .semibold) }
        static func bold(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .bold) }
        static func heavy(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .heavy) }

        /// Large Title 28/700
        static let largeTitle = bold(28)
        /// Title 17/600
        static let title = semibold(17)
        /// Body 13.5/400
        static let body = regular(13.5)
        /// Caption 11/400
        static let caption = regular(11)
    }

    enum Metric {
        /// 最小点击区域
        static let tap: CGFloat = 44
        /// R12 小控件
        static let radiusSmall: CGFloat = 12
        /// R20 卡片
        static let radiusCard: CGFloat = 20
        /// R24 评分卡
        static let radiusScore: CGFloat = 24
        static let cardPadding: CGFloat = 18
        static let stackSpacing: CGFloat = 13
        /// 标签栏内容高度（不含 Home 指示条区域）
        static let tabBarContent: CGFloat = 58
        /// 半折时折痕带宽度
        static let hingeBand: CGFloat = 44
        /// 半折时两侧内容之间的总间距（折痕带 + 两侧留白）
        static let hingeGap: CGFloat = 68
    }
}
