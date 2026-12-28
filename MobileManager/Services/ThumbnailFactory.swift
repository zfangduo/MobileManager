//
//  ThumbnailFactory.swift
//  MobileManager
//
//  为演示相册生成缩略图（与原型的渐变占位图一致）。
//  接入 PhotoKit 后由 PHCachingImageManager 提供真实缩略图。
//

import UIKit
import CoreImage

enum ThumbnailFactory {

    private static let palette: [(UInt32, UInt32)] = [
        (0xF19A3E, 0xE8615A), (0x3E8EF7, 0x2DC2C0), (0x8C6BF0, 0xE8619E),
        (0x2CB88A, 0xB8D96A), (0xF06292, 0x8C6BF0), (0x38C8FF, 0x00E5A0),
    ]

    private static let cache = NSCache<NSString, UIImage>()
    private static let ciContext = CIContext()

    static func image(for category: CleanCategory, index: Int, side: CGFloat) -> UIImage {
        let pixelSide = (side * 2).rounded()
        let key = "\(category.rawValue)-\(index)-\(pixelSide)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let image = render(category: category, index: index, side: side)
        cache.setObject(image, forKey: key)
        return image
    }

    private static func render(category: CleanCategory, index: Int, side: CGFloat) -> UIImage {
        let size = CGSize(width: side, height: side)
        let colors: (UInt32, UInt32)
        switch category {
        case .similar: colors = palette[(index / 2) % palette.count]
        case .screenshot: colors = (0x1E3A8A, 0x0F2A6B)
        case .blurry, .video: colors = palette[index % palette.count]
        }

        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let cg = context.cgContext
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [UIColor(hex: colors.0).cgColor, UIColor(hex: colors.1).cgColor] as CFArray,
                locations: [0, 1]
            )!
            cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: side, y: side), options: [])

            switch category {
            case .screenshot:
                drawScreenshotLines(in: cg, side: side)
            default:
                drawScene(in: cg, side: side, seed: index, shifted: category == .similar && index % 2 == 1)
            }
        }
        return category == .blurry ? blurred(image) : image
    }

    /// 简化的「风景」：太阳 + 两层山丘，让相似、模糊效果可辨认
    private static func drawScene(in cg: CGContext, side: CGFloat, seed: Int, shifted: Bool) {
        let offset: CGFloat = shifted ? side * 0.04 : 0
        cg.setFillColor(UIColor(white: 1, alpha: 0.55).cgColor)
        let sun = side * 0.16
        cg.fillEllipse(in: CGRect(x: side * (0.62 + CGFloat(seed % 3) * 0.04) + offset, y: side * 0.18, width: sun, height: sun))

        cg.setFillColor(UIColor(white: 0, alpha: 0.18).cgColor)
        let back = UIBezierPath()
        back.move(to: CGPoint(x: 0, y: side * 0.72))
        back.addQuadCurve(to: CGPoint(x: side, y: side * 0.62), controlPoint: CGPoint(x: side * 0.45 + offset, y: side * 0.38))
        back.addLine(to: CGPoint(x: side, y: side))
        back.addLine(to: CGPoint(x: 0, y: side))
        back.close()
        cg.addPath(back.cgPath)
        cg.fillPath()

        cg.setFillColor(UIColor(white: 0, alpha: 0.22).cgColor)
        let front = UIBezierPath()
        front.move(to: CGPoint(x: 0, y: side * 0.86))
        front.addQuadCurve(to: CGPoint(x: side, y: side * 0.8), controlPoint: CGPoint(x: side * 0.7 - offset, y: side * 0.6))
        front.addLine(to: CGPoint(x: side, y: side))
        front.addLine(to: CGPoint(x: 0, y: side))
        front.close()
        cg.addPath(front.cgPath)
        cg.fillPath()
    }

    private static func drawScreenshotLines(in cg: CGContext, side: CGFloat) {
        cg.setFillColor(UIColor(white: 1, alpha: 0.55).cgColor)
        let inset = side * 0.1
        let width = side - inset * 2
        let barHeight = side * 0.08 * 0.8
        let widths: [CGFloat] = [1, 0.7, 0.45, 0.6]
        for (row, fraction) in widths.enumerated() {
            let y = inset + CGFloat(row) * (barHeight + side * 0.06 * 0.8)
            let rect = CGRect(x: inset, y: y, width: width * fraction, height: barHeight)
            cg.addPath(UIBezierPath(roundedRect: rect, cornerRadius: 3).cgPath)
        }
        cg.fillPath()
    }

    private static func blurred(_ image: UIImage) -> UIImage {
        guard let input = CIImage(image: image) else { return image }
        let filter = CIFilter(name: "CIGaussianBlur")
        filter?.setValue(input.clampedToExtent(), forKey: kCIInputImageKey)
        filter?.setValue(image.size.width * image.scale * 0.03, forKey: kCIInputRadiusKey)
        guard let output = filter?.outputImage?.cropped(to: input.extent),
              let cgImage = ciContext.createCGImage(output, from: input.extent) else { return image }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: .up)
    }
}
