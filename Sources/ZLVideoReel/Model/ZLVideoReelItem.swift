import Foundation

/// 竖滑条目。
public struct ZLVideoReelItem: Equatable, Hashable {
    /// 条目标识。
    public let id: String
    /// 播放地址。
    public let videoUrl: String
    /// 封面图。
    public var posterUrl: String?
    /// 作者名。
    public var authorName: String?
    /// 发布者头像。
    public var publisherAvatarUrl: String?
    /// 文案。
    public var caption: String?
    /// 是否已赞（展示用）。
    public var liked: Bool
    /// 赞数。
    public var likeCount: Int?
    /// 评论数。
    public var commentCount: Int?
    /// 转发数。
    public var shareCount: Int?

    /// 构造条目。
    public init(
        id: String,
        videoUrl: String,
        posterUrl: String? = nil,
        authorName: String? = nil,
        publisherAvatarUrl: String? = nil,
        caption: String? = nil,
        liked: Bool = false,
        likeCount: Int? = nil,
        commentCount: Int? = nil,
        shareCount: Int? = nil
    ) {
        precondition(!id.trimmingCharacters(in: .whitespaces).isEmpty, "id must not be blank")
        precondition(!videoUrl.trimmingCharacters(in: .whitespaces).isEmpty, "videoUrl must not be blank")
        self.id = id
        self.videoUrl = videoUrl
        self.posterUrl = posterUrl
        self.authorName = authorName
        self.publisherAvatarUrl = publisherAvatarUrl
        self.caption = caption
        self.liked = liked
        self.likeCount = likeCount
        self.commentCount = commentCount
        self.shareCount = shareCount
    }
}
