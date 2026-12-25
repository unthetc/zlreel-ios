import UIKit
import ZLVideoReel

/// Sample 首页。
final class MainViewController: UIViewController {
    private let callbacks = DemoReelCallbacks()
    private let statusLabel = UILabel()
    private let holdSwitch = UISwitch()

    /// 搭建标题、按钮、开关与状态行。
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let title = UILabel()
        title.text = SampleStrings.text("sample_title")
        title.font = .systemFont(ofSize: 28, weight: .bold)

        let subtitle = UILabel()
        subtitle.text = SampleStrings.text("sample_subtitle")
        subtitle.font = .systemFont(ofSize: 14)
        subtitle.textColor = .secondaryLabel
        subtitle.numberOfLines = 0

        let openButton = UIButton(type: .system, primaryAction: UIAction(title: SampleStrings.text("sample_open")) { [weak self] _ in
            self?.openReel()
        })
        openButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)

        let holdLabel = UILabel()
        holdLabel.text = SampleStrings.text("sample_hold_title")
        let holdRow = UIStackView(arrangedSubviews: [holdLabel, holdSwitch])
        holdRow.spacing = 12
        holdRow.alignment = .center

        statusLabel.text = SampleStrings.text("sample_status_idle")
        statusLabel.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [title, subtitle, openButton, holdRow, statusLabel])
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        callbacks.isHoldEnabled = { [weak self] in self?.holdSwitch.isOn ?? false }
        callbacks.onStatus = { [weak self] text in self?.statusLabel.text = text }
    }

    /// 自动打开竖滑。
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if CommandLine.arguments.contains("-open-reel"), presentedViewController == nil, callbacks.requestId == nil {
            openReel()
        }
    }

    /// 打开竖滑：首页 demo 条目。
    private func openReel() {
        callbacks.requestId = ZLVideoReel.open(
            host: self,
            items: DemoFeed.page(0),
            startIndex: 0,
            config: .default(),
            callbacks: callbacks
        )
    }
}
