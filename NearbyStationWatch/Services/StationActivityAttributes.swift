import Foundation

enum StationRole: String, Codable {
    case transfer
    case destination
}

enum DisplayMode: String, Codable {
    case running
    case arriving
    case slow
}

struct StationActivityAttributes {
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
            nextStationName: "受信待ち...",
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
}
