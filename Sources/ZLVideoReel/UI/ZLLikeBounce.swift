import UIKit

/// 点赞回弹动画。
enum ZLLikeBounce {
    private static let upDuration: TimeInterval = 0.12
    private static let downDuration: TimeInterval = 0.16
    private static let peakScale: CGFloat = 1.32

    /// 播放点赞回弹。
    static func play(on view: UIView) {
        view.layer.removeAllAnimations()
        view.transform = .identity
        UIView.animate(
            withDuration: upDuration,
            delay: 0,
            usingSpringWithDamping: 0.55,
            initialSpringVelocity: 0.8,
            options: [.curveEaseOut, .allowUserInteraction]
        ) {
            view.transform = CGAffineTransform(scaleX: peakScale, y: peakScale)
        } completion: { _ in
            UIView.animate(withDuration: downDuration, delay: 0, options: [.allowUserInteraction]) {
                view.transform = .identity
            }
        }
    }
}
