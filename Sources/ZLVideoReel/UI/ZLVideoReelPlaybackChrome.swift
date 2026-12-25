import AVFoundation
import UIKit

/// 当前页播放控件。
/// 缓冲状态。
final class ZLVideoReelPlaybackChrome {
    private static let tickInterval: TimeInterval = 0.1
    private static let liveSeekThrottle: TimeInterval = 0.08

    private let progress: ZLVideoReelProgressView
    private let scrubLabel: ZLVideoReelScrubLabel
    private let ui: ZLVideoReelUIConfiguration

    private weak var page: ZLVideoReelPageCell?
    private weak var playerView: ZLVideoReelPlayerView?
    private var player: AVPlayer?
    private var timeObserver: Any?
    private var observations: [NSKeyValueObservation] = []
    private var lastLiveSeek = Date.distantPast

    /// 绑定进度控件。
    init(progress: ZLVideoReelProgressView, scrubLabel: ZLVideoReelScrubLabel, ui: ZLVideoReelUIConfiguration) {
        self.progress = progress
        self.scrubLabel = scrubLabel
        self.ui = ui
    }

    /// 销毁时确保观察者已移除。
    deinit {
        stopObserving()
    }

    /// 绑定播放器。
    func attach(player: AVPlayer, playerView: ZLVideoReelPlayerView, page: ZLVideoReelPageCell) {
        stopObserving()
        self.player = player
        self.playerView = playerView
        self.page = page

        progress.isSeekEnabled = ui.showProgressBar
        progress.onScrub = ui.showProgressBar ? { [weak self] phase, fraction in self?.handleScrub(phase, fraction) } : nil

        observations = [
            player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] _, _ in self?.refreshChrome() },
            playerView.playerLayer.observe(\.isReadyForDisplay, options: [.initial, .new]) { [weak self] _, _ in
                self?.refreshChrome()
            },
        ]
        if ui.showProgressBar {
            timeObserver = player.addPeriodicTimeObserver(
                forInterval: CMTime(seconds: Self.tickInterval, preferredTimescale: 600),
                queue: .main
            ) { [weak self] _ in self?.tickProgress() }
            tickProgress()
        }
    }

    /// 解绑并复位进度条与提示。
    func detach() {
        stopObserving()
        progress.onScrub = nil
        scrubLabel.isHidden = true
        page?.setLoading(false)
        page?.setPlayIconVisible(false)
        progress.reset()
        player = nil
        playerView = nil
        page = nil
    }

    /// 移除播放观察。
    private func stopObserving() {
        observations.forEach { $0.invalidate() }
        observations.removeAll()
        if let timeObserver {
            player?.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
    }

    /// 刷新播放控件。
    private func refreshChrome() {
        guard let player, let page else { return }
        let status = player.timeControlStatus
        let ready = playerView?.playerLayer.isReadyForDisplay ?? false
        if ready { page.hidePoster() }
        if ui.showLoading, status == .waitingToPlayAtSpecifiedRate {
            page.setLoading(true)
            page.setPlayIconVisible(false)
            return
        }
        page.setLoading(false)
        page.setPlayIconVisible(status == .paused && ready)
    }

    /// 更新进度。
    private func tickProgress() {
        guard let player, !progress.isScrubbing, let duration = resolvedDuration(player) else { return }
        let played = min(max(player.currentTime().seconds, 0), duration)
        let buffered = min(max(bufferedEnd(player), 0), duration)
        progress.setProgress(played: CGFloat(played / duration), buffered: CGFloat(buffered / duration))
    }

    /// 处理进度拖动。
    private func handleScrub(_ phase: ZLVideoReelProgressView.ScrubPhase, _ fraction: CGFloat) {
        switch phase {
        case .began:
            showScrubTime(fraction)
        case .moved:
            showScrubTime(fraction)
            seek(to: fraction, throttle: true)
        case .ended:
            scrubLabel.isHidden = true
            seek(to: fraction, throttle: false)
        case .cancelled:
            scrubLabel.isHidden = true
        }
    }

    /// 显示播放时间。
    private func showScrubTime(_ fraction: CGFloat) {
        guard let player, let duration = resolvedDuration(player) else {
            scrubLabel.isHidden = true
            return
        }
        let position = duration * Double(min(max(fraction, 0), 1))
        scrubLabel.text = "\(Self.formatClock(position, padMinute: true))/\(Self.formatClock(duration, padMinute: false))"
        scrubLabel.isHidden = false
    }

    /// 按比例 seek。
    private func seek(to fraction: CGFloat, throttle: Bool) {
        guard let player, let duration = resolvedDuration(player) else { return }
        if throttle {
            let now = Date()
            guard now.timeIntervalSince(lastLiveSeek) >= Self.liveSeekThrottle else { return }
            lastLiveSeek = now
        }
        let clamped = min(max(fraction, 0), 1)
        let target = CMTime(seconds: duration * Double(clamped), preferredTimescale: 600)
        if throttle {
            player.seek(to: target)
        } else {
            player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
            progress.setProgress(played: clamped, buffered: CGFloat(min(max(bufferedEnd(player), 0), duration) / duration))
        }
    }

    /// 已知且大于 0 的时长（秒）。
    private func resolvedDuration(_ player: AVPlayer) -> Double? {
        guard let seconds = player.currentItem?.duration.seconds, seconds.isFinite, seconds > 0 else { return nil }
        return seconds
    }

    /// 缓冲末端。
    private func bufferedEnd(_ player: AVPlayer) -> Double {
        let now = player.currentTime()
        let ranges = player.currentItem?.loadedTimeRanges.map(\.timeRangeValue) ?? []
        guard let range = ranges.first(where: { $0.containsTime(now) }) ?? ranges.last else { return 0 }
        return CMTimeRangeGetEnd(range).seconds
    }

    /// 把秒数格式化为时钟串。
    private static func formatClock(_ seconds: Double, padMinute: Bool) -> String {
        let total = max(Int(seconds), 0)
        let minutes = total / 60
        let rest = total % 60
        return padMinute ? String(format: "%02d:%02d", minutes, rest) : String(format: "%d:%02d", minutes, rest)
    }
}
