import UIKit

/// 竖滑品牌色与叠加层开关。
public struct ZLVideoReelUIConfiguration: Equatable {
    /// 默认主题色。
    public static let defaultThemeColor = UIColor(red: 7 / 255, green: 193 / 255, blue: 96 / 255, alpha: 1)

    /// 主题色（赞等强调）。
    public let themeColor: UIColor
    /// 显示右侧互动列（赞等）。
    public let showActionColumn: Bool
    /// 显示底部作者与文案。
    public let showCaption: Bool
    /// 底部进度条。
    public let showProgressBar: Bool
    /// 缓冲中心 loading。
    public let showLoading: Bool

    /// 构造 UI 配置。
    public init(
        themeColor: UIColor = ZLVideoReelUIConfiguration.defaultThemeColor,
        showActionColumn: Bool = true,
        showCaption: Bool = true,
        showProgressBar: Bool = true,
        showLoading: Bool = true
    ) {
        self.themeColor = themeColor
        self.showActionColumn = showActionColumn
        self.showCaption = showCaption
        self.showProgressBar = showProgressBar
        self.showLoading = showLoading
    }

    /// 默认 UI 配置。
    public static func `default`() -> ZLVideoReelUIConfiguration {
        ZLVideoReelUIConfiguration()
    }
}
