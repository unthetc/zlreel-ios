import UIKit

/// 竖滑公开入口。
public enum ZLVideoReel {

    /// 全屏打开竖滑。
    @discardableResult
    public static func open(
        host: UIViewController,
        items: [ZLVideoReelItem],
        startIndex: Int = 0,
        config: ZLVideoReelConfiguration = .default(),
        callbacks: ZLVideoReelCallbacks? = nil
    ) -> String {
        precondition(!items.isEmpty, "items must not be empty")
        precondition(Thread.isMainThread, "ZLVideoReel.open must be called on the main thread")
        let session = ZLVideoReelSessionStore.create(
            items: items,
            startIndex: startIndex,
            config: config,
            callbacks: callbacks ?? ZLVideoReelNoopCallbacks()
        )
        topmost(from: host).present(ZLVideoReelViewController(session: session), animated: true)
        return session.requestId
    }

    /// 追加续页条目。
    public static func append(_ requestId: String, more: [ZLVideoReelItem]) {
        onMain { ZLVideoReelSessionStore.get(requestId)?.append(more) }
    }

    /// 更新单条展示态（如赞）。
    public static func updateItem(_ requestId: String, item: ZLVideoReelItem) {
        onMain { ZLVideoReelSessionStore.get(requestId)?.replace(item) }
    }

    /// 半屏叠层时保持播放。
    public static func setHoldPlayback(_ requestId: String, hold: Bool) {
        onMain { ZLVideoReelSessionStore.get(requestId)?.holdPlayback = hold }
    }

    /// 取最上层控制器。
    private static func topmost(from host: UIViewController) -> UIViewController {
        var top = host
        while let presented = top.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }

    /// 切回主线程。
    private static func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }
}
