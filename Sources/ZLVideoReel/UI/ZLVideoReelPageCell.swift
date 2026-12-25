import UIKit

/// 单页内可触发的用户操作。
enum ZLVideoReelPageAction {
    case togglePlay
    case publisher
    case like
    case comment
    case share
}

/// 竖滑单页。
final class ZLVideoReelPageCell: UICollectionViewCell {
    static let reuseIdentifier = "ZLVideoReelPageCell"

    /// 画面视图。
    let playerView = ZLVideoReelPlayerView()
    /// 当前绑定条目。
    private(set) var item: ZLVideoReelItem?
    /// 页内操作回调，携带当前条目。
    var onAction: ((ZLVideoReelPageAction, ZLVideoReelItem) -> Void)?

    private let posterView = UIImageView()
    private let playIconView = UIView()
    private let loadingView = UIActivityIndicatorView(style: .large)
    private let captionStack = UIStackView()
    private let authorLabel = UILabel()
    private let captionLabel = UILabel()
    private let actionColumn = UIStackView()
    private let publisherButton = UIButton(type: .custom)
    private let likeItem = ZLVideoReelActionItemView(symbolName: "heart.fill", accessibilityText: ZLVideoReelStrings.like)
    private let commentItem = ZLVideoReelActionItemView(symbolName: "ellipsis.bubble.fill", accessibilityText: ZLVideoReelStrings.comment)
    private let shareItem = ZLVideoReelActionItemView(symbolName: "paperplane.fill", accessibilityText: ZLVideoReelStrings.share)
    private var posterTask: URLSessionDataTask?
    private var publisherTask: URLSessionDataTask?
    private var posterToken = UUID()
    private var publisherToken = UUID()

    /// 构造并铺好子视图与约束。
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .black
        contentView.clipsToBounds = false
        setUpPlayerLayers()
        setUpCaption()
        setUpActionColumn()
        setUpCenterChrome()
        contentView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleTap)))
    }

    /// 不支持 nib 构造。
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// 重置单页。
    override func prepareForReuse() {
        super.prepareForReuse()
        posterTask?.cancel()
        posterTask = nil
        publisherTask?.cancel()
        publisherTask = nil
        posterToken = UUID()
        publisherToken = UUID()
        posterView.image = nil
        posterView.alpha = 1
        publisherButton.setImage(nil, for: .normal)
        publisherButton.isHidden = true
        playerView.player = nil
        setLoading(false)
        setPlayIconVisible(false)
        item = nil
        onAction = nil
    }

    /// 绑定单页内容。
    func bind(_ item: ZLVideoReelItem, ui: ZLVideoReelUIConfiguration) {
        captionStack.isHidden = !ui.showCaption
        actionColumn.isHidden = !ui.showActionColumn
        setLoading(false)
        setPlayIconVisible(false)

        authorLabel.text = item.authorName
        authorLabel.isHidden = (item.authorName ?? "").isEmpty
        captionLabel.text = item.caption
        captionLabel.isHidden = (item.caption ?? "").isEmpty

        bindActions(item, themeColor: ui.themeColor)
        loadPoster(item.posterUrl)
        loadPublisherAvatar(item.publisherAvatarUrl)
    }

    /// 刷新侧栏。
    func bindActions(_ item: ZLVideoReelItem, themeColor: UIColor) {
        self.item = item
        loadPublisherAvatar(item.publisherAvatarUrl)
        likeItem.bind(count: item.likeCount, tint: item.liked ? themeColor : .white)
        commentItem.bind(count: item.commentCount, tint: .white)
        shareItem.bind(count: item.shareCount, tint: .white)
    }

    /// 首帧后淡出封面。
    func hidePoster() {
        guard posterView.alpha > 0 else { return }
        UIView.animate(withDuration: 0.2) { self.posterView.alpha = 0 }
    }

    /// 缓冲 loading 显隐。
    func setLoading(_ visible: Bool) {
        if visible { loadingView.startAnimating() } else { loadingView.stopAnimating() }
    }

    /// 暂停态中心 play 图标显隐。
    func setPlayIconVisible(_ visible: Bool) {
        playIconView.isHidden = !visible
    }

    /// 铺画面与封面层。
    private func setUpPlayerLayers() {
        posterView.contentMode = .scaleAspectFit
        posterView.clipsToBounds = true
        playerView.isUserInteractionEnabled = false
        posterView.isUserInteractionEnabled = false
        for layerView in [playerView, posterView] {
            layerView.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(layerView)
            NSLayoutConstraint.activate([
                layerView.topAnchor.constraint(equalTo: contentView.topAnchor),
                layerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
                layerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
                layerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            ])
        }
    }

    /// 底部文案。
    private func setUpCaption() {
        authorLabel.font = .systemFont(ofSize: 15, weight: .bold)
        authorLabel.textColor = .white
        captionLabel.font = .systemFont(ofSize: 14)
        captionLabel.textColor = UIColor.white.withAlphaComponent(0.9)
        captionLabel.numberOfLines = 3
        for label in [authorLabel, captionLabel] {
            label.layer.shadowColor = UIColor.black.cgColor
            label.layer.shadowOpacity = 0.8
            label.layer.shadowRadius = 4
            label.layer.shadowOffset = CGSize(width: 0, height: 1)
            label.layer.masksToBounds = false
        }
        captionStack.axis = .vertical
        captionStack.spacing = 6
        captionStack.addArrangedSubview(authorLabel)
        captionStack.addArrangedSubview(captionLabel)
        captionStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(captionStack)
        NSLayoutConstraint.activate([
            captionStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            captionStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -58),
            captionStack.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -40),
        ])
    }

    /// 铺右侧互动列并绑定点击。
    private func setUpActionColumn() {
        actionColumn.axis = .vertical
        actionColumn.alignment = .center
        actionColumn.spacing = 12
        publisherButton.clipsToBounds = true
        publisherButton.layer.cornerRadius = 20
        publisherButton.layer.borderWidth = 1.5
        publisherButton.layer.borderColor = UIColor.white.cgColor
        publisherButton.backgroundColor = UIColor.black.withAlphaComponent(0.2)
        publisherButton.accessibilityLabel = ZLVideoReelStrings.publisher
        publisherButton.isHidden = true
        publisherButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            publisherButton.widthAnchor.constraint(equalToConstant: 40),
            publisherButton.heightAnchor.constraint(equalToConstant: 40),
        ])
        actionColumn.addArrangedSubview(publisherButton)
        [likeItem, commentItem, shareItem].forEach(actionColumn.addArrangedSubview)
        actionColumn.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(actionColumn)
        NSLayoutConstraint.activate([
            actionColumn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            actionColumn.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -100),
        ])
        publisherButton.addTarget(self, action: #selector(handlePublisher), for: .touchUpInside)
        likeItem.button.addTarget(self, action: #selector(handleLike), for: .touchUpInside)
        commentItem.button.addTarget(self, action: #selector(handleComment), for: .touchUpInside)
        shareItem.button.addTarget(self, action: #selector(handleShare), for: .touchUpInside)
    }

    /// 中心播放控件。
    private func setUpCenterChrome() {
        playIconView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        playIconView.layer.cornerRadius = 36
        playIconView.isUserInteractionEnabled = false
        playIconView.isHidden = true
        playIconView.isAccessibilityElement = true
        playIconView.accessibilityLabel = ZLVideoReelStrings.play
        let config = UIImage.SymbolConfiguration(pointSize: 34, weight: .regular)
        let icon = UIImageView(image: UIImage(systemName: "play.fill", withConfiguration: config))
        icon.tintColor = .white
        icon.translatesAutoresizingMaskIntoConstraints = false
        playIconView.addSubview(icon)

        loadingView.color = .white
        loadingView.hidesWhenStopped = true
        loadingView.isUserInteractionEnabled = false

        [playIconView, loadingView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            playIconView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            playIconView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            playIconView.widthAnchor.constraint(equalToConstant: 72),
            playIconView.heightAnchor.constraint(equalToConstant: 72),
            icon.centerXAnchor.constraint(equalTo: playIconView.centerXAnchor, constant: 3),
            icon.centerYAnchor.constraint(equalTo: playIconView.centerYAnchor),
            loadingView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            loadingView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }

    /// 加载封面。
    private func loadPoster(_ urlString: String?) {
        posterTask?.cancel()
        posterTask = nil
        posterView.alpha = 1
        posterView.image = nil
        guard let urlString, !urlString.isEmpty else { return }
        let token = UUID()
        posterToken = token
        posterTask = ZLVideoReelPosterLoader.shared.load(urlString) { [weak self] image in
            guard let self, self.posterToken == token else { return }
            self.posterView.image = image
        }
    }

    /// 加载头像。
    private func loadPublisherAvatar(_ urlString: String?) {
        publisherTask?.cancel()
        publisherTask = nil
        publisherButton.setImage(nil, for: .normal)
        let trimmed = urlString?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else {
            publisherButton.isHidden = true
            return
        }
        publisherButton.isHidden = false
        let token = UUID()
        publisherToken = token
        publisherTask = ZLVideoReelPosterLoader.shared.load(trimmed) { [weak self] image in
            guard let self, self.publisherToken == token else { return }
            self.publisherButton.setImage(image?.withRenderingMode(.alwaysOriginal), for: .normal)
            self.publisherButton.imageView?.contentMode = .scaleAspectFill
            self.publisherButton.contentHorizontalAlignment = .fill
            self.publisherButton.contentVerticalAlignment = .fill
        }
    }

    /// 点画面：切换播放/暂停。
    @objc private func handleTap() {
        notify(.togglePlay)
    }

    /// 点发布者头像。
    @objc private func handlePublisher() {
        notify(.publisher)
    }

    /// 点赞。
    @objc private func handleLike() {
        ZLLikeBounce.play(on: likeItem.button)
        notify(.like)
    }

    /// 点评论。
    @objc private func handleComment() {
        notify(.comment)
    }

    /// 点分享。
    @objc private func handleShare() {
        notify(.share)
    }

    /// 以当前条目回调页内操作。
    private func notify(_ action: ZLVideoReelPageAction) {
        guard let item else { return }
        onAction?(action, item)
    }
}
