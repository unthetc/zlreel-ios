import Foundation

/// 库内文案。
enum ZLVideoReelStrings {
    static var close: String { text("zl_video_reel_close") }
    static var play: String { text("zl_video_reel_play") }
    static var publisher: String { text("zl_video_reel_publisher") }
    static var like: String { text("zl_video_reel_like") }
    static var comment: String { text("zl_video_reel_comment") }
    static var share: String { text("zl_video_reel_share") }
    static var progress: String { text("zl_video_reel_progress") }

    /// 按键从库资源包取本地化串。
    private static func text(_ key: String) -> String {
        NSLocalizedString(key, bundle: .module, comment: "")
    }
}
