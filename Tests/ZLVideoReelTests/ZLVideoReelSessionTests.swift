import XCTest
@testable import ZLVideoReel

/// 会话与配置的纯逻辑测试。
final class ZLVideoReelSessionTests: XCTestCase {

    /// 构造测试条目。
    private func item(_ id: String, liked: Bool = false) -> ZLVideoReelItem {
        ZLVideoReelItem(id: id, videoUrl: "https://example.com/\(id).mp4", liked: liked)
    }

    /// 构造测试会话。
    private func makeSession(_ items: [ZLVideoReelItem], startIndex: Int = 0) -> ZLVideoReelSession {
        ZLVideoReelSessionStore.create(
            items: items,
            startIndex: startIndex,
            config: .default(),
            callbacks: ZLVideoReelNoopCallbacks()
        )
    }

    /// 续页去重。
    func testAppendDeduplicatesAndReportsRange() {
        let session = makeSession([item("a"), item("b")])
        var reported: Range<Int>?
        session.onItemsAppended = { reported = $0 }
        session.append([item("b"), item("c"), item("d")])
        XCTAssertEqual(session.items.map(\.id), ["a", "b", "c", "d"])
        XCTAssertEqual(reported, 2..<4)
    }

    /// 全部重复时不应触发回调。
    func testAppendOfKnownItemsIsSilent() {
        let session = makeSession([item("a")])
        var called = false
        session.onItemsAppended = { _ in called = true }
        session.append([item("a")])
        XCTAssertFalse(called)
    }

    /// 替换单条。
    func testReplacePatchesSingleItem() {
        let session = makeSession([item("a"), item("b")])
        var patched: (Int, ZLVideoReelItem)?
        session.onItemPatched = { patched = ($0, $1) }
        session.replace(item("b", liked: true))
        XCTAssertEqual(patched?.0, 1)
        XCTAssertTrue(session.items[1].liked)
        XCTAssertFalse(session.items[0].liked)
    }

    /// 未知 id 的 replace 应被忽略。
    func testReplaceUnknownIdIsIgnored() {
        let session = makeSession([item("a")])
        var called = false
        session.onItemPatched = { _, _ in called = true }
        session.replace(item("zzz"))
        XCTAssertFalse(called)
    }

    /// startIndex 应夹到合法区间。
    func testStartIndexClampAndStoreLifecycle() {
        let session = makeSession([item("a"), item("b")], startIndex: 99)
        XCTAssertEqual(session.startIndex, 1)
        XCTAssertNotNil(ZLVideoReelSessionStore.get(session.requestId))
        ZLVideoReelSessionStore.remove(session.requestId)
        XCTAssertNil(ZLVideoReelSessionStore.get(session.requestId))
    }

    /// 池大小与续页阈值越界应夹取。
    func testConfigurationClamps() {
        XCTAssertEqual(ZLVideoReelConfiguration(playerPoolSize: 0).playerPoolSize, 1)
        XCTAssertEqual(ZLVideoReelConfiguration(playerPoolSize: 9).playerPoolSize, 4)
        XCTAssertEqual(ZLVideoReelConfiguration.default().playerPoolSize, 3)
        XCTAssertEqual(ZLVideoReelConfiguration(loadMoreThreshold: 0).loadMoreThreshold, 1)
    }
}
