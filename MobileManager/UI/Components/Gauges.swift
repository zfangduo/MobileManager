//
//  Gauges.swift
//  MobileManager
//
//  评分环、电池壳体、面积曲线、进度条。
//

import UIKit
import SnapKit

/// 渐变评分环（132pt 基准，线宽 10）
final class ScoreRingView: UIView {

    private let trackLayer = CAShapeLayer()
    private let progressMask = CAShapeLayer()
    private let gradientLayer = CAGradientLayer()
    private let scoreLabel = UILabel(font: PG.Font.heavy(34), alignment: .center)
    private let captionLabel = UILabel(font: PG.Font.regular(10.5), color: PG.Color.t2, alignment: .center)
    private var sizeConstraint: Constraint?

    var progress: CGFloat = 0 {
        didSet { progressMask.strokeEnd = progress }
    }

    init(diameter: CGFloat) {
        super.init(frame: .zero)
        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = UIColor(white: 1, alpha: 0.07).cgColor
        layer.addSublayer(trackLayer)

        gradientLayer.colors = PG.Gradient.mint.map(\.cgColor)
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        progressMask.fillColor = UIColor.clear.cgColor
        progressMask.strokeColor = UIColor.black.cgColor
        progressMask.lineCap = .round
        gradientLayer.mask = progressMask
        layer.addSublayer(gradientLayer)

        let labels = UIStackView(axis: .vertical, spacing: 2, alignment: .center, views: [scoreLabel, captionLabel])
        addSubview(labels)
        labels.snp.makeConstraints { $0.center.equalToSuperview() }
        snp.makeConstraints { sizeConstraint = $0.size.equalTo(diameter).constraint }
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(score: Int, caption: String) {
        scoreLabel.text = "\(score)"
        captionLabel.text = caption
        progress = CGFloat(score) / 100
        accessibilityLabel = "综合健康评分 \(score) 分，\(caption)"
    }

    func setDiameter(_ diameter: CGFloat) {
        sizeConstraint?.update(offset: diameter)
        scoreLabel.font = PG.Font.heavy(34 * diameter / 132)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let lineWidth = 10 * bounds.width / 132
        let radius = (min(bounds.width, bounds.height) - lineWidth) / 2
        let path = UIBezierPath(
            arcCenter: CGPoint(x: bounds.midX, y: bounds.midY),
            radius: radius,
            startAngle: -.pi / 2,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        trackLayer.frame = bounds
        trackLayer.path = path.cgPath
        trackLayer.lineWidth = lineWidth
        gradientLayer.frame = bounds
        progressMask.frame = bounds
        progressMask.path = path.cgPath
        progressMask.lineWidth = lineWidth
        progressMask.strokeEnd = progress
    }
}

/// 发光绿填充的电池壳体（140×70）
final class BatteryGaugeView: UIView {

    private let shell = UIView()
    private let nub = UIView()
    private let fill = GradientView(colors: PG.Gradient.battery, start: CGPoint(x: 0, y: 0.5), end: CGPoint(x: 1, y: 0.5))
    private let percentLabel = UILabel(font: PG.Font.heavy(22), alignment: .center)
    private var fillWidth: Constraint?
    private let inset: CGFloat = 6

    init() {
        super.init(frame: .zero)
        shell.layer.borderWidth = 3
        shell.layer.borderColor = UIColor(white: 1, alpha: 0.22).cgColor
        shell.layer.cornerRadius = 16
        shell.layer.cornerCurve = .continuous
        addSubview(shell)
        shell.snp.makeConstraints {
            $0.top.bottom.leading.equalToSuperview()
            $0.width.equalTo(140)
            $0.height.equalTo(70)
        }

        nub.backgroundColor = UIColor(white: 1, alpha: 0.22)
        nub.layer.cornerRadius = 4
        nub.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        addSubview(nub)
        nub.snp.makeConstraints {
            $0.leading.equalTo(shell.snp.trailing).offset(3)
            $0.centerY.equalTo(shell)
            $0.width.equalTo(7)
            $0.height.equalTo(19)
            $0.trailing.equalToSuperview()
        }

        fill.layer.cornerRadius = 9
        fill.layer.cornerCurve = .continuous
        fill.layer.shadowColor = PG.Color.mint.cgColor
        fill.layer.shadowOpacity = 0.5
        fill.layer.shadowRadius = 9
        fill.layer.shadowOffset = .zero
        shell.addSubview(fill)
        fill.snp.makeConstraints {
            $0.leading.top.bottom.equalToSuperview().inset(inset)
            fillWidth = $0.width.equalTo(0).constraint
        }

        shell.addSubview(percentLabel)
        percentLabel.snp.makeConstraints { $0.center.equalToSuperview() }
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setLevel(_ level: Float) {
        let clamped = CGFloat(max(0, min(1, level)))
        fillWidth?.update(offset: (140 - inset * 2) * clamped)
        percentLabel.text = "\(Int((clamped * 100).rounded()))%"
        fill.setColors(clamped <= 0.2 ? [PG.Color.amber, PG.Color.red] : PG.Gradient.battery)
        fill.layer.shadowColor = (clamped <= 0.2 ? PG.Color.red : PG.Color.mint).cgColor
        accessibilityLabel = "当前电量 \(percentLabel.text ?? "")"
    }
}

/// 面积曲线（电量曲线、CPU 实时曲线）
final class AreaChartView: UIView {

    private let fillLayer = CAShapeLayer()
    private let fillGradient = CAGradientLayer()
    private let lineLayer = CAShapeLayer()

    /// 归一化坐标，y = 0 为顶部
    var points: [CGPoint] = [] {
        didSet { setNeedsLayout() }
    }

    init(color: UIColor, fillOpacity: CGFloat) {
        super.init(frame: .zero)
        fillGradient.colors = [color.withAlphaComponent(fillOpacity).cgColor, color.withAlphaComponent(0).cgColor]
        fillGradient.mask = fillLayer
        layer.addSublayer(fillGradient)

        lineLayer.fillColor = UIColor.clear.cgColor
        lineLayer.strokeColor = color.cgColor
        lineLayer.lineWidth = 2.5
        lineLayer.lineJoin = .round
        lineLayer.lineCap = .round
        layer.addSublayer(lineLayer)
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 用均匀分布的数值序列设置曲线
    func setValues(_ values: [Double], maxValue: Double) {
        guard values.count > 1 else { return }
        points = values.enumerated().map { index, value in
            CGPoint(x: CGFloat(index) / CGFloat(values.count - 1), y: 1 - CGFloat(min(value, maxValue) / maxValue))
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard points.count > 1 else { return }
        let inset = lineLayer.lineWidth / 2
        let height = bounds.height - inset * 2
        let mapped = points.map { CGPoint(x: $0.x * bounds.width, y: inset + $0.y * height) }

        let line = UIBezierPath()
        line.move(to: mapped[0])
        mapped.dropFirst().forEach(line.addLine(to:))

        let area = line.copy() as! UIBezierPath
        area.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
        area.addLine(to: CGPoint(x: 0, y: bounds.height))
        area.close()

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fillGradient.frame = bounds
        fillLayer.frame = bounds
        fillLayer.path = area.cgPath
        lineLayer.frame = bounds
        lineLayer.path = line.cgPath
        CATransaction.commit()
    }
}

/// 圆头进度条（扫描进度、内存、磁盘）
final class ProgressBarView: UIView {

    private let fill: GradientView
    private var fillWidth: Constraint?

    var progress: CGFloat = 0 {
        didSet { updateFill() }
    }

    init(colors: [UIColor], height: CGFloat) {
        fill = GradientView(colors: colors, start: CGPoint(x: 0, y: 0.5), end: CGPoint(x: 1, y: 0.5))
        super.init(frame: .zero)
        backgroundColor = PG.Color.card2
        layer.cornerRadius = height / 2
        clipsToBounds = true
        fill.layer.cornerRadius = height / 2
        addSubview(fill)
        fill.snp.makeConstraints {
            $0.leading.top.bottom.equalToSuperview()
            fillWidth = $0.width.equalTo(0).constraint
        }
        snp.makeConstraints { $0.height.equalTo(height) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateFill()
    }

    private func updateFill() {
        fillWidth?.update(offset: bounds.width * max(0, min(1, progress)))
    }
}
