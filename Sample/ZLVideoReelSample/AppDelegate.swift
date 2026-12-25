import UIKit

/// Sample 入口。
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    /// 启动后创建窗口并展示首页。
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = MainViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
