import UIKit

/// 评论半屏面板。
final class DemoCommentPanel: UIView {
    private let onClose: () -> Void

    /// 构造面板。
    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
        super.init(frame: .zero)
        backgroundColor = UIColor(white: 0.12, alpha: 0.96)
        layer.cornerRadius = 16
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]

        let title = UILabel()
        title.text = SampleStrings.text("sample_comment_title")
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.textColor = .white

        let body = UILabel()
        body.text = SampleStrings.text("sample_comment_body")
        body.font = .systemFont(ofSize: 14)
        body.textColor = UIColor.white.withAlphaComponent(0.8)
        body.numberOfLines = 0

        let close = UIButton(type: .system)
        close.setTitle(SampleStrings.text("sample_close"), for: .normal)
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [title, body, close])
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
        ])
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 点关闭。
    @objc private func closeTapped() {
        onClose()
    }
}

/// 分享选人演示页。
final class DemoShareViewController: UIViewController {
    private let holdOn: Bool

    /// 构造分享页。
    init(holdOn: Bool) {
        self.holdOn = holdOn
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 搭建标题、说明与返回按钮。
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let title = UILabel()
        title.text = SampleStrings.text("sample_share_title")
        title.font = .systemFont(ofSize: 20, weight: .semibold)

        let hint = UILabel()
        hint.text = SampleStrings.text(holdOn ? "sample_share_hold_on" : "sample_share_hold_off")
        hint.font = .systemFont(ofSize: 14)
        hint.textColor = .secondaryLabel
        hint.numberOfLines = 0
        hint.textAlignment = .center

        let back = UIButton(type: .system)
        back.setTitle(SampleStrings.text("sample_back"), for: .normal)
        back.addTarget(self, action: #selector(backTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [title, hint, back])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    /// 返回竖滑。
    @objc private func backTapped() {
        dismiss(animated: true)
    }
}
