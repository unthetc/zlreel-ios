import ZLVideoReel

/// Sample 专用片源。
enum DemoFeed {
    /// 单页条数。
    static let pageSize = 4

    private struct Clip {
        let name: String
        let videoUrl: String
    }

    private static let clips: [Clip] = [
        Clip(name: "BigBuckBunny", videoUrl: "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/720/Big_Buck_Bunny_720_10s_2MB.mp4"),
        Clip(name: "Jellyfish", videoUrl: "https://test-videos.co.uk/vids/jellyfish/mp4/h264/720/Jellyfish_720_10s_2MB.mp4"),
        Clip(name: "Sintel", videoUrl: "https://test-videos.co.uk/vids/sintel/mp4/h264/720/Sintel_720_10s_2MB.mp4"),
        Clip(name: "BigBuckBunny360", videoUrl: "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4"),
        Clip(name: "Jellyfish360", videoUrl: "https://test-videos.co.uk/vids/jellyfish/mp4/h264/360/Jellyfish_360_10s_1MB.mp4"),
        Clip(name: "Sintel360", videoUrl: "https://test-videos.co.uk/vids/sintel/mp4/h264/360/Sintel_360_10s_1MB.mp4"),
    ]

    /// 生成演示页。
    static func page(_ index: Int) -> [ZLVideoReelItem] {
        (0..<pageSize).map { offset in
            let serial = index * pageSize + offset
            let clip = clips[serial % clips.count]
            return ZLVideoReelItem(
                id: "demo_\(serial)",
                videoUrl: clip.videoUrl,
                posterUrl: "https://picsum.photos/seed/zlreel\(serial)/540/960",
                authorName: SampleStrings.format("sample_author_format", clip.name),
                caption: SampleStrings.format("sample_caption_format", serial + 1),
                liked: false,
                likeCount: 10 + serial,
                commentCount: serial,
                shareCount: serial % 5
            )
        }
    }
}
