import UIKit

/// 竖滑事件回调。
public protocol ZLVideoReelCallbacks: AnyObject {
    /// 关闭竖滑。
    func onClose()

    /// 当前页变化。
    func onPageChanged(index: Int, item: ZLVideoReelItem)

    /// 发布者头像回调。
    func onPublisherClick(host: ZLVideoReelViewController, item: ZLVideoReelItem)

    /// 点赞回调。
    func onLikeClick(host: ZLVideoReelViewController, item: ZLVideoReelItem)

    /// 评论回调。
    func onCommentClick(host: ZLVideoReelViewController, item: ZLVideoReelItem)

    /// 转发/分享回调。
    func onShareClick(host: ZLVideoReelViewController, item: ZLVideoReelItem)

    /// 近底续页回调。
    func onLoadMore(requestId: String)
}

public extension ZLVideoReelCallbacks {
    /// 默认不处理关闭。
    func onClose() {}

    /// 默认不处理翻页。
    func onPageChanged(index: Int, item: ZLVideoReelItem) {}

    /// 默认不处理发布者。
    func onPublisherClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {}

    /// 默认不处理点赞。
    func onLikeClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {}

    /// 默认不处理评论。
    func onCommentClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {}

    /// 默认不处理分享。
    func onShareClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {}

    /// 默认不处理续页。
    func onLoadMore(requestId: String) {}
}

/// 未传回调时的空实现。
final class ZLVideoReelNoopCallbacks: ZLVideoReelCallbacks {}
