//
//  PhotoCell.swift
//  MobileManager
//

import UIKit
import SnapKit

final class PhotoCell: UICollectionViewCell {

    static let reuseIdentifier = "PhotoCell"

    private let imageView = UIImageView()
    private let checkCircle = UILabel(font: PG.Font.heavy(11), color: .clear, alignment: .center)
    private let keepBadge = PaddedLabel(text: "留 ★", font: PG.Font.bold(9), color: PG.Color.onMint, background: PG.Color.mint.withAlphaComponent(0.9))
    private let playIcon = UILabel("▶", font: .systemFont(ofSize: 20), color: UIColor(white: 1, alpha: 0.9), alignment: .center)
    private let videoTag = PaddedLabel(text: "", font: PG.Font.medium(9), color: UIColor(white: 0.93, alpha: 1), background: UIColor(white: 0, alpha: 0.55))

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 8
        contentView.layer.cornerCurve = .continuous
        contentView.clipsToBounds = true
        contentView.layer.borderColor = PG.Color.mint.cgColor

        imageView.contentMode = .scaleAspectFill
        contentView.addSubview(imageView)
        imageView.snp.makeConstraints { $0.edges.equalToSuperview() }

        playIcon.layer.shadowColor = UIColor.black.cgColor
        playIcon.layer.shadowOpacity = 0.5
        playIcon.layer.shadowRadius = 4
        playIcon.layer.shadowOffset = CGSize(width: 0, height: 2)
        contentView.addSubview(playIcon)
        playIcon.snp.makeConstraints { $0.center.equalToSuperview() }

        contentView.addSubview(keepBadge)
        keepBadge.snp.makeConstraints { $0.top.leading.equalToSuperview().inset(6) }
        contentView.addSubview(videoTag)
        videoTag.snp.makeConstraints { $0.leading.bottom.equalToSuperview().inset(6) }

        checkCircle.text = "✓"
        checkCircle.layer.cornerRadius = 10
        checkCircle.layer.borderWidth = 1.5
        checkCircle.clipsToBounds = true
        contentView.addSubview(checkCircle)
        checkCircle.snp.makeConstraints {
            $0.top.trailing.equalToSuperview().inset(6)
            $0.size.equalTo(20)
        }
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(category: CleanCategory, index: Int, selected: Bool, side: CGFloat) {
        imageView.image = ThumbnailFactory.image(for: category, index: index, side: side)
        let isKeep = category.isKeepSuggestion(at: index)
        keepBadge.isHidden = !isKeep
        let isVideo = category == .video
        playIcon.isHidden = !isVideo
        videoTag.isHidden = !isVideo
        if isVideo {
            videoTag.text = "\(Self.durations[index % Self.durations.count]) · \(Format.size(mb: category.perItemMB))"
        }

        contentView.layer.borderWidth = selected ? 2 : 0
        checkCircle.backgroundColor = selected ? PG.Color.mint : UIColor(white: 0, alpha: 0.45)
        checkCircle.layer.borderColor = (selected ? PG.Color.mint : UIColor(white: 1, alpha: 0.6)).cgColor
        checkCircle.textColor = selected ? PG.Color.onMint : .clear

        var label = "\(category.name) 第 \(index + 1) 项"
        if isKeep { label += "，建议保留" }
        if isVideo { label += "，\(videoTag.text ?? "")" }
        accessibilityLabel = label
        accessibilityTraits = selected ? [.button, .selected] : .button
    }

    private static let durations = ["0:42", "1:15", "2:08", "0:58", "3:21", "1:47"]
}

final class PaddedLabel: UIView {

    private let label: UILabel

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    init(text: String, font: UIFont, color: UIColor, background: UIColor) {
        label = UILabel(text, font: font, color: color)
        super.init(frame: .zero)
        backgroundColor = background
        layer.cornerRadius = 6
        addSubview(label)
        label.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
