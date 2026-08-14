import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

enum StationRole: String, Codable {
    case transfer      // 乗換駅(将来のステップ3で使用)
    case destination   // 目的駅(将来のステップ3で使用)
}

struct StationActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var departureStationName: String?
        var nextStationName: String
        var distanceMeters: Int
        var etaSeconds: Double?
        var isApproaching: Bool
        var isAtStation: Bool
        var displayMode: DisplayMode
        var stationRole: StationRole?
        var signalLost: Bool
        var updatedAt: Date

        static let placeholder = ContentState(
            departureStationName: nil,
            nextStationName: "取得中...",
            distanceMeters: 0,
            etaSeconds: nil,
            isApproaching: true,
            isAtStation: false,
            displayMode: .running,
            stationRole: nil,
            signalLost: false,
            updatedAt: Date()
        )
    }

    var startedAt: Date
}
