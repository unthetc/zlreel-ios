import UIKit

/// 侧栏单个操作。
final class ZLVideoReelActionItemView: UIStackView {
    /// 图标热区边长。
    static let iconSize: CGFloat = 32
    private static let symbolPointSize: CGFloat = 26

    /// 图标按钮。
    let button = UIButton(type: .custom)
    private let countLabel = UILabel()

    /// 以 SF Symbol 名构造。
    init(symbolName: String, accessibilityText: String) {
        super.init(frame: .zero)
        axis = .vertical
        alignment = .center
        spacing = 2

        let config = UIImage.SymbolConfiguration(pointSize: Self.symbolPointSize, weight: .regular)
        button.setImage(UIImage(systemName: symbolName, withConfiguration: config)?.withRenderingMode(.alwaysTemplate), for: .normal)
        button.tintColor = .white
        button.accessibilityLabel = accessibilityText
        Self.applySoftShadow(to: button.layer, radius: 3, opacity: 0.45)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: Self.iconSize),
            button.heightAnchor.constraint(equalToConstant: Self.iconSize),
        ])

        countLabel.font = .systemFont(ofSize: 11)
        countLabel.textColor = .white
        Self.applySoftShadow(to: countLabel.layer, radius: 3, opacity: 0.8)

        addArrangedSubview(button)
        addArrangedSubview(countLabel)
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 更新图标与计数。
    func bind(count: Int?, tint: UIColor) {
        button.tintColor = tint
        countLabel.isHidden = count == nil
        countLabel.text = count.map(String.init)
    }

    /// 图标软阴影。
    private static func applySoftShadow(to layer: CALayer, radius: CGFloat, opacity: Float) {
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = opacity
        layer.shadowRadius = radius
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.masksToBounds = false
    }
}
