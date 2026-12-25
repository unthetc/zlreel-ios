import Foundation

/// 竖滑启动会话。
enum ZLVideoReelSessionStore {
    private static let lock = NSLock()
    private static var sessions: [String: ZLVideoReelSession] = [:]

    /// 创建会话。
    static func create(
        items: [ZLVideoReelItem],
        startIndex: Int,
        config: ZLVideoReelConfiguration,
        callbacks: ZLVideoReelCallbacks
    ) -> ZLVideoReelSession {
        let session = ZLVideoReelSession(
            requestId: UUID().uuidString,
            items: items,
            startIndex: min(max(startIndex, 0), max(items.count - 1, 0)),
            config: config,
            callbacks: callbacks
        )
        lock.lock()
        sessions[session.requestId] = session
        lock.unlock()
        return session
    }

    /// 取会话。
    static func get(_ requestId: String) -> ZLVideoReelSession? {
        lock.lock()
        defer { lock.unlock() }
        return sessions[requestId]
    }

    /// 移除会话。
    static func remove(_ requestId: String) {
        lock.lock()
        sessions[requestId] = nil
        lock.unlock()
    }
}

/// 竖滑会话。
final class ZLVideoReelSession {
    let requestId: String
    private(set) var items: [ZLVideoReelItem]
    let startIndex: Int
    let config: ZLVideoReelConfiguration
    let callbacks: ZLVideoReelCallbacks

    /// 续页回调。
    var onItemsAppended: ((Range<Int>) -> Void)?
    /// 单条替换回调。
    var onItemPatched: ((Int, ZLVideoReelItem) -> Void)?
    /// 半屏叠层时保持播放。
    var holdPlayback = false

    /// 构造会话。
    init(
        requestId: String,
        items: [ZLVideoReelItem],
        startIndex: Int,
        config: ZLVideoReelConfiguration,
        callbacks: ZLVideoReelCallbacks
    ) {
        self.requestId = requestId
        self.items = items
        self.startIndex = startIndex
        self.config = config
        self.callbacks = callbacks
    }

    /// 追加去重后的续页。
    func append(_ more: [ZLVideoReelItem]) {
        var known = Set(items.map(\.id))
        let oldCount = items.count
        for item in more where known.insert(item.id).inserted {
            items.append(item)
        }
        if items.count > oldCount {
            onItemsAppended?(oldCount..<items.count)
        }
    }

    /// 替换单条展示。
    func replace(_ item: ZLVideoReelItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
        onItemPatched?(index, item)
    }
}
