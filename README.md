# zlreel-ios

找事 App 组件库 · [github.com/unthetc/zlreel-ios](https://github.com/unthetc/zlreel-ios)

Download 找事: [website](https://quzhaoshi.com/) · [App Store](https://apps.apple.com/cn/app/%E6%89%BE%E4%BA%8B/id1619284612)

Swift full-screen vertical video reel. Standalone Swift Package plus a runnable sample app. Public surface: `ZLVideoReel` / `ZLVideoReelItem` / `ZLVideoReelConfiguration` / callbacks (host maps domain models → items).

- **Engine**: `AVPlayer` pool (configured 1…4, **runtime floor 3** = current + previous + next; active key and views still showing that player are never evicted)
- **List**: `UICollectionView`, one full page per item, paging; playback switches only after the scroll settles
- **Playback**: `AVPlayerLayer` with `resizeAspect` (whole frame visible, letterboxed); poster shown first and faded out on first frame
- **Progress**: bottom bar on the host layer (honors the bottom safe area); drag or tap to seek; `mm:ss/m:ss` hint while dragging
- **Side column**: solid white SF Symbols (like / comment / share), no dark disc, soft shadow, theme color when liked
- **Out of scope**: business models, networking, feed/auth

License: [Apache-2.0](LICENSE) · [NOTICE](NOTICE)

## Layout

| Path | Role |
|------|------|
| `Package.swift`, `Sources/ZLVideoReel` | Library (module `ZLVideoReel`, iOS 14+) |
| `Tests/ZLVideoReelTests` | Session / configuration unit tests |
| `Sample` | Standalone demo app (public HTTPS demo clips) |

## Public API

```swift
import ZLVideoReel

final class Host: ZLVideoReelCallbacks {
    func onLoadMore(requestId: String) {
        ZLVideoReel.append(requestId, more: nextPage)
    }
    func onLikeClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {
        var updated = item
        updated.liked.toggle()
        ZLVideoReel.updateItem(host.requestId, item: updated)   // patches one page, no reload
    }
    func onCommentClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) {
        // mount a half-screen panel into host.overlayContainer, then unhide it
    }
    func onShareClick(host: ZLVideoReelViewController, item: ZLVideoReelItem) { }
    func onPageChanged(index: Int, item: ZLVideoReelItem) { }
    func onClose() { }
}

let requestId = ZLVideoReel.open(
    host: viewController,
    items: [
        ZLVideoReelItem(
            id: "1",
            videoUrl: "https://example.com/a.mp4",
            posterUrl: "https://example.com/cover.jpg",
            authorName: "@demo",
            caption: "hello",
            likeCount: 12,
            commentCount: 3,
            shareCount: 1
        ),
    ],
    startIndex: 0,
    config: .default(),
    callbacks: hostCallbacks
)

ZLVideoReel.setHoldPlayback(requestId, hold: true)   // overlay covers the reel: keep playing on disappear
```

`callbacks` is retained by the session until the reel closes.

| API | Notes |
|-----|-------|
| `ZLVideoReel.open(host:items:startIndex:config:callbacks:) -> String` | Presents full screen; `items` must not be empty; main thread only |
| `ZLVideoReel.append(_:more:)` | De-duplicates by `id`; inserts at the tail without reloading existing pages |
| `ZLVideoReel.updateItem(_:item:)` | Replaces one item by `id` and patches only that page |
| `ZLVideoReel.setHoldPlayback(_:hold:)` | Reset to `false` automatically when the reel appears again |
| `ZLVideoReelCallbacks` | `onClose`, `onPageChanged`, `onLikeClick`, `onCommentClick`, `onShareClick`, `onLoadMore` (all optional) |
| `ZLVideoReelConfiguration` | `playerPoolSize` (default 3, clamped to 1…4; values below 3 are raised to 3 at runtime), `autoPlay`, `loopCurrent`, `loadMoreThreshold`, `ui` |
| `ZLVideoReelUIConfiguration` | `themeColor`, `showActionColumn`, `showCaption`, `showProgressBar`, `showLoading` |
| `ZLVideoReelViewController.overlayContainer` | Host overlay layer (hidden by default; empty areas pass touches through) |

Map your domain models to `ZLVideoReelItem` in the app layer; keep network, feed and auth out of this library.

## Lifecycle

- Page settles on a new item: previous page pauses and detaches, new page plays, neighbors are only prepared (never decoded in parallel).
- App enters background or the reel disappears: all players pause (unless `holdPlayback` is `true` for the disappear case). Closing releases the whole pool.

## Integration

Add the local package (or a Git URL) and link the `ZLVideoReel` product:

```swift
.package(url: "https://github.com/unthetc/zlreel-ios.git", exact: "0.1.0")
```

## Sample

`Sample` is an XcodeGen-described app (the generated `ZLVideoReelSample.xcodeproj` is committed):

- Opens a reel with public demo clips, appends pages on `onLoadMore`, toggles like through `updateItem`, shows a comment panel inside `overlayContainer`, and exposes a "hold playback" switch used by the share demo.
- Pass `-open-reel` as a launch argument to open the reel automatically.

## Build

```bash
cd zlreel-ios
xcodebuild -scheme ZLVideoReel -destination 'generic/platform=iOS Simulator' build
xcodebuild test -scheme ZLVideoReel -destination 'platform=iOS Simulator,name=iPhone 17'

cd Sample
xcodegen generate   # optional: regenerate the project from project.yml
xcodebuild -project ZLVideoReelSample.xcodeproj -scheme ZLVideoReelSample \
  -destination 'generic/platform=iOS Simulator' build
```
