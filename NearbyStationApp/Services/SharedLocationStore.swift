import Foundation
import WidgetKit

/// アプリ本体・Widget Extension・Watch(コンプリケーション)間でのデータ共有ストア。
/// App Group IDは実際にXcodeで作成したものに書き換えること。
enum SharedLocationStore {
    static let appGroupID = "group.com.yourname.nearbystation"
    private static let key = "latestStationState"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    static func save(_ state: StationActivityAttributes.ContentState) {
        guard let defaults = defaults else { return }
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: key)
        }
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    static func load() -> StationActivityAttributes.ContentState? {
        guard let defaults = defaults,
              let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(StationActivityAttributes.ContentState.self, from: data)
    }
}
