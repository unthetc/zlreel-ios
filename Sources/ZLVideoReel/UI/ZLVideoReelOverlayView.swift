import UIKit

/// 业务叠层容器。
final class ZLVideoReelOverlayView: UIView {
    /// 空白区域穿透到下层竖滑。
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self ? nil : hit
    }
}
