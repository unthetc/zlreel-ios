import UIKit

/// 底部可拖进度。
final class ZLVideoReelProgressView: UIView {

    /// 拖动阶段。
    enum ScrubPhase {
        case began
        case moved
        case ended
        case cancelled
    }

    /// 进度拖动回调。
    var onScrub: ((ScrubPhase, CGFloat) -> Void)?
    /// 是否允许拖动 seek。
    var isSeekEnabled = true {
        didSet {
            if !isSeekEnabled, isScrubbing { endScrub(commit: false) }
        }
    }
    /// 是否正在拖动。
    private(set) var isScrubbing = false

    private let touchSlop: CGFloat = 8
    private var playedFraction: CGFloat = 0
    private var bufferedFraction: CGFloat = 0
    private var dragDecided = false
    private var dragHorizontal = false
    private var downPoint: CGPoint = .zero

    /// 构造透明绘制视图。
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isAccessibilityElement = true
        accessibilityLabel = ZLVideoReelStrings.progress
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 设置已播与缓冲比例 0～1。
    func setProgress(played: CGFloat, buffered: CGFloat) {
        guard !isScrubbing else { return }
        playedFraction = min(max(played, 0), 1)
        bufferedFraction = min(max(buffered, 0), 1)
        setNeedsDisplay()
    }

    /// 清零。
    func reset() {
        if isScrubbing { endScrub(commit: false) }
        playedFraction = 0
        bufferedFraction = 0
        setNeedsDisplay()
    }

    /// 绘制轨道、缓冲、已播与圆点。
    override func draw(_ rect: CGRect) {
        let w = bounds.width
        let h = bounds.height
        guard w > 0, h > 0 else { return }
        let barHeight = isScrubbing ? max(3, h * 0.28) : max(1.5, h * 0.16)
        let top = (h - barHeight) / 2
        let radius = barHeight / 2

        fillBar(width: w, top: top, height: barHeight, radius: radius, color: UIColor.white.withAlphaComponent(0.3))
        if bufferedFraction > 0 {
            fillBar(width: w * bufferedFraction, top: top, height: barHeight, radius: radius,
                    color: UIColor.white.withAlphaComponent(0.5))
        }
        if playedFraction > 0 {
            fillBar(width: w * playedFraction, top: top, height: barHeight, radius: radius, color: .white)
        }
        let thumbRadius = isScrubbing ? max(5, h * 0.32) : max(3, h * 0.22)
        let centerX = min(max(w * playedFraction, thumbRadius), w - thumbRadius)
        UIColor.white.setFill()
        UIBezierPath(
            ovalIn: CGRect(x: centerX - thumbRadius, y: h / 2 - thumbRadius, width: thumbRadius * 2, height: thumbRadius * 2)
        ).fill()
    }

    /// 记录按下点。
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isSeekEnabled, let touch = touches.first else { return }
        downPoint = touch.location(in: self)
        dragDecided = false
        dragHorizontal = false
    }

    /// 判定进度拖动。
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isSeekEnabled, let touch = touches.first else { return }
        let point = touch.location(in: self)
        if !dragDecided {
            let dx = point.x - downPoint.x
            let dy = point.y - downPoint.y
            guard abs(dx) >= touchSlop || abs(dy) >= touchSlop else { return }
            dragDecided = true
            dragHorizontal = abs(dx) >= abs(dy)
            if dragHorizontal { beginScrub(fractionFor(point.x)) }
        } else if dragHorizontal, isScrubbing {
            updateScrub(fractionFor(point.x))
        }
    }

    /// 结束进度拖动。
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isSeekEnabled, let touch = touches.first else { return }
        let fraction = fractionFor(touch.location(in: self).x)
        if isScrubbing {
            updateScrub(fraction)
            endScrub(commit: true)
        } else if !dragDecided {
            beginScrub(fraction)
            endScrub(commit: true)
        }
        dragDecided = false
        dragHorizontal = false
    }

    /// 系统取消：放弃本次拖动。
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isScrubbing { endScrub(commit: false) }
        dragDecided = false
        dragHorizontal = false
    }

    /// 填充一段圆角条。
    private func fillBar(width: CGFloat, top: CGFloat, height: CGFloat, radius: CGFloat, color: UIColor) {
        color.setFill()
        UIBezierPath(roundedRect: CGRect(x: 0, y: top, width: width, height: height), cornerRadius: radius).fill()
    }

    /// 把横坐标换算为 0～1 比例。
    private func fractionFor(_ x: CGFloat) -> CGFloat {
        guard bounds.width > 0 else { return 0 }
        return min(max(x / bounds.width, 0), 1)
    }

    /// 进入拖动态。
    private func beginScrub(_ fraction: CGFloat) {
        isScrubbing = true
        playedFraction = fraction
        setNeedsDisplay()
        onScrub?(.began, fraction)
    }

    /// 拖动中更新比例。
    private func updateScrub(_ fraction: CGFloat) {
        playedFraction = fraction
        setNeedsDisplay()
        onScrub?(.moved, fraction)
    }

    /// 结束拖动。
    private func endScrub(commit: Bool) {
        let fraction = playedFraction
        isScrubbing = false
        setNeedsDisplay()
        onScrub?(commit ? .ended : .cancelled, fraction)
    }
}
