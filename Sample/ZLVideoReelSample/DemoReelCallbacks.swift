import UIKit
import ZLVideoReel

/// Sample 回调。
final class DemoReelCallbacks: ZLVideoReelCallbacks {
    /// 竖滑会话 id。
    var requestId: String?
    /// 读取「分享时保持播放」开关。
    var isHoldEnabled: () -> Bool = { false }
    /// 状态文案回调。
    var onStatus: (String) -> Void = { _ in }

    private var nextPage = 1
    private var loadingMore = false

    /// 竖滑关闭：复位状态。
    func onClose() {
        requestId = nil
        nextPage = 1
        loadingMore = false
        onStatus(SampleStrings.text("sample_status_closed"))
    }

    /// 翻页：回报页码。
    func onPageChanged(index: Int, item: ZLVideoReelItem) {
        onStatus(SampleStrings.format("sample_status_page", index + 1))
    }

    /// 切换点赞。
    func onLikeClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {
        var updated = item
        updated.liked.toggle()
        updated.likeCount = max((item.likeCount ?? 0) + (updated.liked ? 1 : -1), 0)
        ZLVideoReel.updateItem(host.requestId, item: updated)
        let state = SampleStrings.text(updated.liked ? "sample_status_liked_on" : "sample_status_liked_off")
        onStatus(SampleStrings.format("sample_status_like", item.id, state))
    }

    /// 打开评论面板。
    func onCommentClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {
        let container = host.overlayContainer
        guard container.isHidden else { return }
        let panel = DemoCommentPanel { [weak container] in
            container?.subviews.forEach { $0.removeFromSuperview() }
            container?.isHidden = true
        }
        panel.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            panel.heightAnchor.constraint(equalTo: container.heightAnchor, multiplier: 0.4),
        ])
        container.isHidden = false
    }

    /// 打开分享页。
    func onShareClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {
        let hold = isHoldEnabled()
        ZLVideoReel.setHoldPlayback(host.requestId, hold: hold)
        host.present(DemoShareViewController(holdOn: hold), animated: true)
    }

    /// 模拟续页。
    func onLoadMore(requestId: String) {
        guard !loadingMore else { return }
        loadingMore = true
        let page = nextPage
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self else { return }
            self.loadingMore = false
            guard self.requestId == requestId else { return }
            self.nextPage = page + 1
            ZLVideoReel.append(requestId, more: DemoFeed.page(page))
            self.onStatus(SampleStrings.text("sample_status_load_more"))
        }
    }
}
