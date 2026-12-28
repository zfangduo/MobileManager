//
//  Toast.swift
//  MobileManager
//

import UIKit
import SnapKit

enum Toast {

    private static weak var current: UIView?

    static func show(_ message: String, in window: UIWindow? = keyWindow) {
        guard let window else { return }
        current?.removeFromSuperview()

        let label = UILabel(message, font: PG.Font.medium(13), lines: 2, alignment: .center)
        let container = UIView()
        container.backgroundColor = UIColor(red: 22 / 255, green: 28 / 255, blue: 42 / 255, alpha: 0.96)
        container.layer.borderWidth = 1
        container.layer.borderColor = PG.Color.line.cgColor
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.4
        container.layer.shadowRadius = 15
        container.layer.shadowOffset = CGSize(width: 0, height: 10)
        container.isUserInteractionEnabled = false
        container.addSubview(label)
        label.snp.makeConstraints { $0.edges.equalToSuperview().inset(UIEdgeInsets(top: 11, left: 20, bottom: 11, right: 20)) }

        window.addSubview(container)
        // 书本半折时提示出现在右半屏（操作区），不压在折痕上
        let isBook = LayoutEnvironment.shared.mode == .book
        container.snp.makeConstraints {
            $0.top.equalTo(window.safeAreaLayoutGuide).offset(10)
            if isBook {
                $0.centerX.equalTo(window.snp.trailing).multipliedBy(0.75)
                $0.width.lessThanOrEqualTo(window.snp.width).multipliedBy(0.5).offset(-40)
            } else {
                $0.centerX.equalToSuperview()
                $0.width.lessThanOrEqualToSuperview().offset(-48)
            }
        }
        window.layoutIfNeeded()
        container.layer.cornerRadius = container.bounds.height / 2

        container.alpha = 0
        container.transform = CGAffineTransform(translationX: 0, y: -8)
        UIView.animate(withDuration: 0.25) {
            container.alpha = 1
            container.transform = .identity
        }
        UIAccessibility.post(notification: .announcement, argument: message)
        current = container

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak container] in
            guard let container else { return }
            UIView.animate(withDuration: 0.25, animations: {
                container.alpha = 0
                container.transform = CGAffineTransform(translationX: 0, y: -8)
            }, completion: { _ in container.removeFromSuperview() })
        }
    }

    private static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }
}
