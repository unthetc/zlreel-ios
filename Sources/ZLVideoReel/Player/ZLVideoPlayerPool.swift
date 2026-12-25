import AVFoundation
import UIKit

/// AVPlayer 池。
final class ZLVideoPlayerPool {
    /// 非活跃预载项的前向缓冲上限（秒）。
    private static let idleForwardBuffer: TimeInterval = 2

    private let maxSize: Int
    private let loopCurrent: Bool
    private var players: [String: AVPlayer] = [:]
    private var urls: [String: String] = [:]
    private var recency: [String] = []
    private var attachedViews: [String: WeakPlayerView] = [:]
    private var activeKey: String?
    private var endObserver: NSObjectProtocol?

    /// 构造播放器池。
    init(maxSize: Int, loopCurrent: Bool) {
        self.maxSize = max(maxSize, 1)
        self.loopCurrent = loopCurrent
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] note in
            self?.handleItemEnded(note.object as? AVPlayerItem)
        }
    }

    /// 销毁时移除播完监听。
    deinit {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
    }

    /// 取得播放器。
    @discardableResult
    func prepare(key: String, videoUrl: String) -> AVPlayer {
        assertMainThread()
        touch(key)
        if let existing = players[key] {
            if urls[key] != videoUrl {
                existing.pause()
                existing.replaceCurrentItem(with: makeItem(videoUrl))
                urls[key] = videoUrl
            }
            return existing
        }
        let player = AVPlayer(playerItem: makeItem(videoUrl))
        player.actionAtItemEnd = .none
        players[key] = player
        urls[key] = videoUrl
        applyBufferPolicy(key: key)
        // 保护新建播放器。
        evictIfNeeded(protecting: key)
        return player
    }

    /// 挂载播放器。
    func attach(key: String, to playerView: ZLVideoReelPlayerView) {
        assertMainThread()
        guard let player = players[key] else { return }
        if let previous = attachedViews[key]?.view, previous !== playerView {
            previous.player = nil
        }
        playerView.player = player
        attachedViews[key] = WeakPlayerView(playerView)
    }

    /// 只播指定项。
    func playOnly(key: String) {
        assertMainThread()
        activeKey = key
        touch(key)
        for (candidate, player) in players {
            if candidate == key {
                applyBufferPolicy(key: candidate)
                if attachedViews[candidate]?.view?.player === player {
                    player.play()
                }
            } else {
                player.pause()
                applyBufferPolicy(key: candidate)
            }
        }
    }

    /// 挂载并播放。
    func attachAndPlay(key: String, to playerView: ZLVideoReelPlayerView) {
        attach(key: key, to: playerView)
        playOnly(key: key)
    }

    /// 暂停全部（保留实例与进度）。
    func pauseAll() {
        assertMainThread()
        activeKey = nil
        players.values.forEach { $0.pause() }
    }

    /// 暂停指定 key。
    func pauseKey(_ key: String) {
        assertMainThread()
        players[key]?.pause()
        if activeKey == key { activeKey = nil }
    }

    /// 页离开：拆画面并停该 key。
    func detachView(key: String, from playerView: ZLVideoReelPlayerView) {
        assertMainThread()
        if attachedViews[key]?.view === playerView {
            attachedViews[key] = nil
        }
        playerView.player = nil
        pauseKey(key)
    }

    /// 按 key 拆画面。
    func detachKey(_ key: String) {
        assertMainThread()
        attachedViews[key]?.view?.player = nil
        attachedViews[key] = nil
        pauseKey(key)
    }

    /// 切换播放状态。
    func togglePlayPause(key: String) {
        assertMainThread()
        guard let player = players[key] else { return }
        if player.timeControlStatus != .paused {
            pauseKey(key)
            return
        }
        guard let view = attachedViews[key]?.view else { return }
        if isAtEnd(player) {
            player.seek(to: .zero)
        }
        attachAndPlay(key: key, to: view)
    }

    /// 释放池内全部。
    func releaseAll() {
        assertMainThread()
        activeKey = nil
        attachedViews.values.forEach { $0.view?.player = nil }
        attachedViews.removeAll()
        let snapshot = Array(players.values)
        players.removeAll()
        urls.removeAll()
        recency.removeAll()
        snapshot.forEach(release)
    }

    /// 处理播完。
    private func handleItemEnded(_ item: AVPlayerItem?) {
        guard loopCurrent, let item,
              let entry = players.first(where: { $0.value.currentItem === item }),
              entry.key == activeKey else { return }
        entry.value.seek(to: .zero)
        entry.value.play()
    }

    /// 逐出空闲播放器。
    private func evictIfNeeded(protecting: String? = nil) {
        while players.count > maxSize {
            guard let victim = recency.first(where: {
                !isProtected($0) && $0 != protecting
            }) else { return }
            attachedViews[victim] = nil
            if let player = players.removeValue(forKey: victim) {
                release(player)
            }
            urls[victim] = nil
            recency.removeAll { $0 == victim }
        }
    }

    /// 判断播放器可否逐出。
    private func isProtected(_ key: String) -> Bool {
        if key == activeKey { return true }
        guard let view = attachedViews[key]?.view else {
            attachedViews[key] = nil
            return false
        }
        if let player = players[key], view.player === player {
            return true
        }
        attachedViews[key] = nil
        return false
    }

    /// 标记 key 为最近使用。
    private func touch(_ key: String) {
        recency.removeAll { $0 == key }
        recency.append(key)
    }

    /// 设置缓冲策略。
    private func applyBufferPolicy(key: String) {
        players[key]?.currentItem?.preferredForwardBufferDuration =
            key == activeKey ? 0 : Self.idleForwardBuffer
    }

    /// 由地址串构造媒体项。
    private func makeItem(_ videoUrl: String) -> AVPlayerItem? {
        URL(string: videoUrl).map { AVPlayerItem(url: $0) }
    }

    /// 当前时间是否已到片尾。
    private func isAtEnd(_ player: AVPlayer) -> Bool {
        guard let item = player.currentItem, item.duration.isNumeric else { return false }
        return player.currentTime().seconds >= item.duration.seconds - 0.05
    }

    /// 停止并清空播放器资源。
    private func release(_ player: AVPlayer) {
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    /// 校验主线程。
    private func assertMainThread() {
        precondition(Thread.isMainThread, "ZLVideoPlayerPool must be used on the main thread")
    }
}

/// 弱引用画面视图。
private struct WeakPlayerView {
    weak var view: ZLVideoReelPlayerView?

    /// 包装视图。
    init(_ view: ZLVideoReelPlayerView) {
        self.view = view
    }
}
