import UIKit

/// 封面图加载。
final class ZLVideoReelPosterLoader {
    /// 全局共享实例。
    static let shared = ZLVideoReelPosterLoader()

    private let cache = NSCache<NSString, UIImage>()
    private let session = URLSession(configuration: .default)

    /// 加载封面。
    @discardableResult
    func load(_ urlString: String, completion: @escaping (UIImage?) -> Void) -> URLSessionDataTask? {
        let key = urlString as NSString
        if let cached = cache.object(forKey: key) {
            completion(cached)
            return nil
        }
        guard let url = URL(string: urlString) else {
            completion(nil)
            return nil
        }
        let task = session.dataTask(with: url) { [weak self] data, _, _ in
            let image = data.flatMap(UIImage.init(data:))
            if let image { self?.cache.setObject(image, forKey: key) }
            DispatchQueue.main.async { completion(image) }
        }
        task.resume()
        return task
    }
}
