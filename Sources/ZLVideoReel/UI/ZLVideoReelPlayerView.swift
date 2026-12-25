import AVFoundation
import UIKit

/// 播放画面视图。
final class ZLVideoReelPlayerView: UIView {

    /// 播放器图层类型。
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    /// 画面图层。
    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }

    /// 当前渲染的播放器。
    var player: AVPlayer? {
        get { playerLayer.player }
        set { playerLayer.player = newValue }
    }

    /// 构造播放器视图。
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        playerLayer.videoGravity = .resizeAspect
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
