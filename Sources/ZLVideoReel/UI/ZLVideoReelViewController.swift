import AVFoundation
import UIKit

/// 全屏竖滑页。
public final class ZLVideoReelViewController: UIViewController {
    private static let maxPlayAttempts = 20
    private static let playRetryDelay: TimeInterval = 0.032

    /// 竖滑会话 id。
    public let requestId: String
    /// 业务叠层容器。
    public let overlayContainer: UIView = ZLVideoReelOverlayView()

    private let session: ZLVideoReelSession
    private let pool: ZLVideoPlayerPool
    private let layout = UICollectionViewFlowLayout()
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
    private let progressView = ZLVideoReelProgressView()
    private let scrubLabel = ZLVideoReelScrubLabel()
    private let closeButton = UIButton(type: .custom)
    private lazy var chrome = ZLVideoReelPlaybackChrome(
        progress: progressView,
        scrubLabel: scrubLabel,
        ui: session.config.ui
    )
    private var currentPosition = -1
    private var loadMoreSentForCount = -1
    private var didStart = false
    private var didClose = false
    private var playRetry: DispatchWorkItem?
    private var lifecycleObservers: [NSObjectProtocol] = []

    /// 构造竖滑页。
    init(session: ZLVideoReelSession) {
        self.session = session
        self.requestId = session.requestId
        // 播放器池下限。
        self.pool = ZLVideoPlayerPool(
            maxSize: Self.runtimePoolSize(session.config.playerPoolSize),
            loopCurrent: session.config.loopCurrent
        )
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        overrideUserInterfaceStyle = .dark
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 销毁时释放会话。
    deinit {
        lifecycleObservers.forEach { NotificationCenter.default.removeObserver($0) }
        finalizeClose()
    }

    /// 状态栏隐藏，画面铺满。
    public override var prefersStatusBarHidden: Bool { true }

    /// 锁定竖屏。
    public override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    /// 搭建竖滑页。
    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureAudioSession()
        setUpCollectionView()
        setUpHostChrome()
        setUpOverlay()
        bindSession()
        observeAppLifecycle()
    }

    /// 同步页高。
    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = collectionView.bounds.size
        guard size.width > 0, size.height > 0 else { return }
        if layout.itemSize != size {
            layout.itemSize = size
            layout.invalidateLayout()
            collectionView.layoutIfNeeded()
            let page = currentPosition >= 0 ? currentPosition : session.startIndex
            collectionView.contentOffset = CGPoint(x: 0, y: CGFloat(page) * size.height)
        }
        if !didStart {
            didStart = true
            selectPage(session.startIndex)
        }
    }

    /// 页面再次出现。
    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        session.holdPlayback = false
        if session.config.autoPlay, currentPosition >= 0 {
            playPosition(currentPosition)
        }
    }

    /// 页面消失时暂停。
    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if !session.holdPlayback {
            pool.pauseAll()
        }
    }

    /// 关闭后释放会话。
    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed {
            finalizeClose()
        }
    }

    /// 关闭竖滑。
    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    /// 释放会话。
    private func finalizeClose() {
        guard !didClose else { return }
        didClose = true
        playRetry?.cancel()
        chrome.detach()
        session.onItemsAppended = nil
        session.onItemPatched = nil
        pool.releaseAll()
        ZLVideoReelSessionStore.remove(requestId)
        session.callbacks.onClose()
    }

    /// 配置音频会话。
    private func configureAudioSession() {
        let audio = AVAudioSession.sharedInstance()
        try? audio.setCategory(.playback, mode: .moviePlayback)
        try? audio.setActive(true)
    }

    /// 配置竖向整页分页列表。
    private func setUpCollectionView() {
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        collectionView.backgroundColor = .black
        collectionView.isPagingEnabled = true
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.showsVerticalScrollIndicator = false
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(ZLVideoReelPageCell.self, forCellWithReuseIdentifier: ZLVideoReelPageCell.reuseIdentifier)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    /// 顶底播放控件。
    private func setUpHostChrome() {
        progressView.isHidden = !session.config.ui.showProgressBar
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
        closeButton.tintColor = .white
        closeButton.accessibilityLabel = ZLVideoReelStrings.close
        closeButton.layer.shadowColor = UIColor.black.cgColor
        closeButton.layer.shadowOpacity = 0.45
        closeButton.layer.shadowRadius = 3
        closeButton.layer.shadowOffset = CGSize(width: 0, height: 1)
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        [scrubLabel, progressView, closeButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            progressView.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -4),
            progressView.heightAnchor.constraint(equalToConstant: 28),
            scrubLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            scrubLabel.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -40),
            closeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            closeButton.topAnchor.constraint(equalTo: guide.topAnchor, constant: 8),
            closeButton.widthAnchor.constraint(equalToConstant: 40),
            closeButton.heightAnchor.constraint(equalToConstant: 40),
        ])
    }

    /// 业务叠层铺满并置顶，默认隐藏。
    private func setUpOverlay() {
        overlayContainer.isHidden = true
        overlayContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlayContainer)
        NSLayoutConstraint.activate([
            overlayContainer.topAnchor.constraint(equalTo: view.topAnchor),
            overlayContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlayContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlayContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    /// 注册会话回调。
    private func bindSession() {
        session.onItemsAppended = { [weak self] range in
            self?.insertAppended(range)
        }
        session.onItemPatched = { [weak self] index, item in
            self?.patchVisibleCell(at: index, item: item)
        }
    }

    /// 处理后台切换。
    private func observeAppLifecycle() {
        let center = NotificationCenter.default
        lifecycleObservers = [
            center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
                self?.pool.pauseAll()
            },
            center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self, self.view.window != nil, self.session.config.autoPlay, self.currentPosition >= 0 else { return }
                self.playPosition(self.currentPosition)
            },
        ]
    }

    /// 插入续页。
    private func insertAppended(_ range: Range<Int>) {
        collectionView.performBatchUpdates {
            collectionView.insertItems(at: range.map { IndexPath(item: $0, section: 0) })
        } completion: { [weak self] _ in
            guard let self, self.currentPosition >= 0 else { return }
            self.loadMoreSentForCount = -1
            self.prefetchNeighbors(of: self.currentPosition)
        }
    }

    /// 刷新侧栏。
    private func patchVisibleCell(at index: Int, item: ZLVideoReelItem) {
        let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ZLVideoReelPageCell
        cell?.bindActions(item, themeColor: session.config.ui.themeColor)
    }

    /// 停稳后按偏移换算页码并切播。
    private func settleOnVisiblePage() {
        let height = collectionView.bounds.height
        guard height > 0 else { return }
        let page = Int((collectionView.contentOffset.y / height).rounded())
        selectPage(min(max(page, 0), session.items.count - 1))
    }

    /// 切页并开播。
    private func selectPage(_ position: Int) {
        guard position != currentPosition, session.items.indices.contains(position) else { return }
        let previous = currentPosition
        currentPosition = position
        if previous >= 0 {
            releasePage(at: previous)
        }
        playPosition(position)
        session.callbacks.onPageChanged(index: position, item: session.items[position])
        maybeLoadMore(from: position)
    }

    /// 划走的页。
    private func releasePage(at position: Int) {
        guard session.items.indices.contains(position) else { return }
        let key = session.items[position].id
        chrome.detach()
        if let cell = collectionView.cellForItem(at: IndexPath(item: position, section: 0)) as? ZLVideoReelPageCell {
            pool.detachView(key: key, from: cell.playerView)
        } else {
            pool.detachKey(key)
        }
    }

    /// 播放指定页。
    private func playPosition(_ position: Int, attempt: Int = 0) {
        playRetry?.cancel()
        guard session.items.indices.contains(position) else { return }
        guard let cell = collectionView.cellForItem(at: IndexPath(item: position, section: 0)) as? ZLVideoReelPageCell else {
            guard attempt < Self.maxPlayAttempts else { return }
            let work = DispatchWorkItem { [weak self] in self?.playPosition(position, attempt: attempt + 1) }
            playRetry = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.playRetryDelay, execute: work)
            return
        }
        let item = session.items[position]
        let player = pool.prepare(key: item.id, videoUrl: item.videoUrl)
        if session.config.autoPlay {
            pool.attachAndPlay(key: item.id, to: cell.playerView)
        } else {
            pool.attach(key: item.id, to: cell.playerView)
        }
        chrome.attach(player: player, playerView: cell.playerView, page: cell)
        prefetchNeighbors(of: position)
    }

    /// 运行时池大小：至少 3。
    private static func runtimePoolSize(_ configured: Int) -> Int {
        max(configured, 3)
    }

    /// 预载邻页。
    private func prefetchNeighbors(of position: Int) {
        let slots = Self.runtimePoolSize(session.config.playerPoolSize) - 1
        guard slots > 0 else { return }
        let candidates = [position + 1, position - 1, position + 2]
        for index in candidates.prefix(slots) where session.items.indices.contains(index) {
            let item = session.items[index]
            pool.prepare(key: item.id, videoUrl: item.videoUrl)
        }
    }

    /// 近底续页。
    private func maybeLoadMore(from position: Int) {
        let count = session.items.count
        guard count > 0, position >= count - session.config.loadMoreThreshold, loadMoreSentForCount != count else { return }
        loadMoreSentForCount = count
        session.callbacks.onLoadMore(requestId: requestId)
    }

    /// 页内操作。
    private func handle(_ action: ZLVideoReelPageAction, item: ZLVideoReelItem) {
        switch action {
        case .togglePlay: pool.togglePlayPause(key: item.id)
        case .publisher: session.callbacks.onPublisherClick(host: self, item: item)
        case .like: session.callbacks.onLikeClick(host: self, item: item)
        case .comment: session.callbacks.onCommentClick(host: self, item: item)
        case .share: session.callbacks.onShareClick(host: self, item: item)
        }
    }
}

extension ZLVideoReelViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    /// 条数取自会话。
    public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        session.items.count
    }

    /// 复用页并绑定条目与操作回调。
    public func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ZLVideoReelPageCell.reuseIdentifier, for: indexPath)
        guard let page = cell as? ZLVideoReelPageCell else { return cell }
        page.bind(session.items[indexPath.item], ui: session.config.ui)
        page.onAction = { [weak self] action, item in self?.handle(action, item: item) }
        return page
    }

    /// 页滑出屏幕。
    public func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard indexPath.item != currentPosition, session.items.indices.contains(indexPath.item),
              let page = cell as? ZLVideoReelPageCell else { return }
        pool.detachView(key: session.items[indexPath.item].id, from: page.playerView)
    }

    /// 减速停稳后切播。
    public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        settleOnVisiblePage()
    }

    /// 无减速抬手即停稳时切播。
    public func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { settleOnVisiblePage() }
    }

    /// 程序化滚动结束后切播。
    public func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        settleOnVisiblePage()
    }
}
