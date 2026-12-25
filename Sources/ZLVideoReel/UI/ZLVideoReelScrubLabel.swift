import UIKit

/// 拖动时间提示。
final class ZLVideoReelScrubLabel: UILabel {
    private let insets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)

    /// 构造半透明圆角等宽数字标签。
    override init(frame: CGRect) {
        super.init(frame: frame)
        font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        textColor = .white
        textAlignment = .center
        backgroundColor = UIColor.black.withAlphaComponent(0.8)
        layer.cornerRadius = 8
        layer.masksToBounds = true
        isHidden = true
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 在文字四周留出内边距。
    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    /// 内容尺寸加上内边距。
    override var intrinsicContentSize: CGSize {
        let base = super.intrinsicContentSize
        return CGSize(width: base.width + insets.left + insets.right, height: base.height + insets.top + insets.bottom)
    }
}
