import Foundation

/// 竖滑配置。
public struct ZLVideoReelConfiguration: Equatable {
    /// 默认播放器池大小。
    public static let defaultPoolSize = 3
    /// 池大小合法区间。
    public static let poolSizeRange = 1...4

    /// 播放器池上限。
    public let playerPoolSize: Int
    /// 进入页是否自动播放。
    public let autoPlay: Bool
    /// 播完是否循环当前条。
    public let loopCurrent: Bool
    /// 续页阈值。
    public let loadMoreThreshold: Int
    /// 品牌 UI。
    public let ui: ZLVideoReelUIConfiguration

    /// 构造配置。
    public init(
        playerPoolSize: Int = ZLVideoReelConfiguration.defaultPoolSize,
        autoPlay: Bool = true,
        loopCurrent: Bool = true,
        loadMoreThreshold: Int = 2,
        ui: ZLVideoReelUIConfiguration = .default()
    ) {
        self.playerPoolSize = min(max(playerPoolSize, Self.poolSizeRange.lowerBound), Self.poolSizeRange.upperBound)
        self.autoPlay = autoPlay
        self.loopCurrent = loopCurrent
        self.loadMoreThreshold = max(loadMoreThreshold, 1)
        self.ui = ui
    }

    /// 默认配置。
    public static func `default`() -> ZLVideoReelConfiguration {
        ZLVideoReelConfiguration()
    }
}
