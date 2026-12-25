import Foundation

/// Sample 文案。
enum SampleStrings {
    /// 按键取本地化串。
    static func text(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    /// 取带占位符的本地化串。
    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: text(key), arguments: args)
    }
}
